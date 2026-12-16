-- MICCOTRANSPORT STAGE 1 DATABASE
-- Run this entire script in Supabase > SQL Editor > New query.
-- Do not put your Supabase service_role key in the website.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null default 'operator' check (role in ('operator','admin')),
  full_name text,
  created_at timestamptz not null default now()
);

create table if not exists public.operators (
  id uuid primary key references auth.users(id) on delete cascade,
  business_name text not null,
  slug text not null unique,
  business_type text not null,
  contact_name text not null,
  phone text not null,
  email text not null,
  town text not null,
  status text not null default 'pending'
    check (status in ('pending','approved','rejected','suspended')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists operators_status_idx on public.operators(status);
create index if not exists operators_created_at_idx on public.operators(created_at desc);

-- Security-definer helper avoids recursive RLS checks on profiles.
create or replace function public.is_micco_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

revoke all on function public.is_micco_admin() from public;
grant execute on function public.is_micco_admin() to authenticated;

-- Create a profile and a pending operator record whenever a new auth user signs up.
create or replace function public.handle_new_micco_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  insert into public.profiles (id, role, full_name)
  values (
    new.id,
    'operator',
    coalesce(nullif(meta->>'contact_name',''), split_part(new.email,'@',1))
  )
  on conflict (id) do nothing;

  insert into public.operators (
    id, business_name, slug, business_type, contact_name, phone, email, town, status
  )
  values (
    new.id,
    coalesce(nullif(meta->>'business_name',''), 'Business name required'),
    coalesce(nullif(meta->>'slug',''), 'operator-' || replace(new.id::text,'-','')),
    coalesce(nullif(meta->>'business_type',''), 'Other'),
    coalesce(nullif(meta->>'contact_name',''), 'Contact person'),
    coalesce(nullif(meta->>'phone',''), 'Not supplied'),
    coalesce(new.email,''),
    coalesce(nullif(meta->>'town',''), 'Not supplied'),
    'pending'
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created_micco on auth.users;
create trigger on_auth_user_created_micco
after insert on auth.users
for each row execute procedure public.handle_new_micco_user();

alter table public.profiles enable row level security;
alter table public.operators enable row level security;

drop policy if exists "Users read own profile or admins read all" on public.profiles;
create policy "Users read own profile or admins read all"
on public.profiles for select to authenticated
using (id = auth.uid() or public.is_micco_admin());

drop policy if exists "Operators read own record or admins read all" on public.operators;
create policy "Operators read own record or admins read all"
on public.operators for select to authenticated
using (id = auth.uid() or public.is_micco_admin());

drop policy if exists "Admins update operator status" on public.operators;
create policy "Admins update operator status"
on public.operators for update to authenticated
using (public.is_micco_admin())
with check (public.is_micco_admin());

-- No client-side insert/delete policies are granted for these tables.
-- New operator records are created only by the trusted signup trigger.
-- Only an administrator can update an operator record/status.

grant select on public.profiles to authenticated;
grant select on public.operators to authenticated;
grant update on public.operators to authenticated;

-- IMPORTANT: After creating your own account through the website and confirming
-- its email, replace YOUR-ADMIN-EMAIL below with your exact email and run:
-- update public.profiles p
-- set role = 'admin'
-- from auth.users u
-- where p.id = u.id and lower(u.email) = lower('YOUR-ADMIN-EMAIL');
--
-- Run this promotion query only for an account you personally control.
