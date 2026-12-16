[README_SETUP.txt](https://github.com/user-attachments/files/36424945/README_SETUP.txt)
# MiccoTransport — Stage 1

## Included
- `index.html`: responsive landing page, operator signup/login, operator account status, administrator dashboard.
- `supabase_stage1.sql`: database tables, signup trigger, row-level security and admin policies.

## 1. Create Supabase project
1. Visit https://supabase.com and create a new project named `MiccoTransport`.
2. Choose a strong database password and keep it private.
3. Wait for the project to finish provisioning.
4. Open **SQL Editor** → **New query**.
5. Paste the full contents of `supabase_stage1.sql` and run it.

## 2. Configure the website
1. In Supabase open **Project Settings** → **API** (or **Data API / API Keys**, depending on the dashboard layout).
2. Copy the Project URL.
3. Copy the publishable/anon public key. It is safe to use in a browser when Row Level Security is correctly enabled.
4. Open `index.html` in a code editor.
5. Find:
   - `YOUR_SUPABASE_PROJECT_URL`
   - `YOUR_SUPABASE_ANON_PUBLIC_KEY`
6. Replace them with your real Project URL and publishable/anon public key.
7. Do not use the `service_role` or secret key in the HTML file.

## 3. Configure email authentication
1. In Supabase open **Authentication** → **URL Configuration**.
2. For local testing, add your local development URL if required.
3. When deployed, set the Site URL to your actual Cloudflare Pages domain.
4. Add that domain to the Redirect URLs allow-list.
5. Configure SMTP/custom email delivery before public launch. Supabase's default email service is intended for limited testing and may have sending limits.

## 4. Test operator registration
1. Open the website.
2. Register a test transport business using an email you control.
3. If email confirmation is enabled, open the confirmation email.
4. Log in. The account should show **pending approval**.
5. Check Supabase **Table Editor** → `operators`; the new operator should appear with `pending` status.

## 5. Make your own administrator account
1. Register using the email address you will use as the platform owner.
2. Confirm the email and sign in once so the profile is created.
3. In Supabase SQL Editor, run the following after replacing the email:

   ```sql
   update public.profiles p
   set role = 'admin'
   from auth.users u
   where p.id = u.id
     and lower(u.email) = lower('YOUR-ADMIN-EMAIL');
   ```
4. Sign out and sign back in. You should now see the administrator dashboard.

Do not promote an email address you do not control. Never share your Supabase database password or secret/service-role key.

## 6. Deploy on Cloudflare Pages
For the simplest first deployment:
1. Create a GitHub repository, e.g. `miccotransport`.
2. Put `index.html` in the repository root.
3. Connect the repository to Cloudflare Pages.
4. Use the static HTML/no-build setup. Build command can be left blank; output directory is `/` if accepted by the setup, or use the repository root according to the Pages Git integration screen.
5. Deploy and test registration/login on the live domain.
6. Add the final domain to Supabase Authentication URL Configuration.

## Stage 1 limitations
- Stage 1 does not yet include vehicles, routes, schedules, seat inventory, public operator booking pages or live payment processing.
- Cash, EFT and online payment support are planned for later stages. Do not collect card details in this Stage 1 website.
- The operator booking slug is reserved in the database, but the public booking page will be built in Stage 3.
- This is a starter implementation. Before accepting real customer data, test the RLS policies and configure reliable email delivery, backups and production monitoring.
