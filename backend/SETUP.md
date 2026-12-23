# Homely backend setup

Homely is a standalone project. Do not point it at either Snowballz Supabase project.

## What this backend includes

- Supabase Auth-backed household accounts. New signups automatically receive a private household.
- Postgres tables for household membership, tasks, groceries, reminders, calendar events, bill tracking, orders/returns, mail records, maintenance, laundry, home organization, Sasha conversations, and chat history.
- Row Level Security on every exposed table.
- The `sasha` Edge Function, which authenticates the signed-in user, reads only that user's household data, calls the OpenAI Responses API, and executes a small allowlist of household actions.
- Sasha specialist capabilities for groceries, tasks, reminders, calendar, bill tracking, order tracking, maintenance, laundry, and home organization, coordinated by Sasha Core.

This is the safe first backend foundation. It does **not** yet automate external shopping sites, checkout, payments, or sending email. Those need separate OAuth/API integrations or a controlled browser worker, plus explicit approval gates.

## 1. Create a NEW Supabase project

1. Open https://supabase.com/dashboard.
2. Choose **New project**.
3. Name it **Homely**.
4. Choose a strong database password and save it somewhere safe.
5. Pick a region close to your users.
6. Wait for provisioning to finish.

Do not select the existing Snowballz or SnowballzV2 projects.

## 2. Apply the database migration

Open the new Homely project → **SQL Editor** → **New query**.
Copy and run the complete contents of:

`supabase/migrations/20261222000000_homely_backend.sql`

The migration creates the household schema, signup trigger, indexes, grants, and RLS policies.

## 3. Configure Auth

In Supabase → **Authentication** → **URL Configuration**:

- Site URL: your published Homely URL, e.g. `https://googleclassroom1234.github.io/overall-maneger/`
- Add that exact URL to Redirect URLs.
- Configure the email confirmation setting you want before inviting real users.

The signup trigger creates one household and makes the new user its owner.

## 4. Add Edge Function secrets

In Supabase → **Edge Functions** → **Secrets**, add:

- `OPENAI_API_KEY` — your OpenAI API key.
- `OPENAI_MODEL` — optional; defaults to `gpt-4.1-mini`.

Supabase provides `SUPABASE_URL` and project API key variables to hosted Edge Functions. The function uses the caller's publishable/anon key and JWT, so RLS remains in force. Never put the OpenAI key or a Supabase secret/service-role key in browser code, GitHub, or a public config file.

For local development, copy `supabase/functions/.env.example` to `supabase/functions/.env` and fill in the values. The real `.env` is ignored by Git.

## 5. Deploy the Sasha function

Install the Supabase CLI, then run these commands from the repository root:

```bash
supabase login
supabase link --project-ref YOUR_NEW_HOMELY_PROJECT_REF
supabase functions deploy sasha
```

Set the function secrets either in the Supabase Dashboard or from a local secret file:

```bash
supabase secrets set OPENAI_API_KEY=YOUR_OPENAI_API_KEY
supabase secrets set OPENAI_MODEL=gpt-4.1-mini
```

The deployed endpoint will be:

`https://YOUR_NEW_HOMELY_PROJECT_REF.supabase.co/functions/v1/sasha`

## 6. Frontend connection (next wiring step)

The current GitHub Pages frontend is still a local demo. To make sign-in and Sasha chat live, add the new project's **Project URL** and **publishable key** to the browser client, then wire Supabase Auth and invoke the `sasha` function with the signed-in session. Only the publishable key belongs in the browser. The UI must never receive the OpenAI key or Supabase secret key.

## 7. Smoke test

After the migration and deployment:

1. Create a test account in Homely Auth.
2. Confirm a household and owner membership were created.
3. Sign in and invoke `sasha` with a JSON body such as:
   `{"message":"Add paper towels to my grocery list"}`
4. Confirm the response says the item was added.
5. Check `grocery_items` and confirm the row belongs to the test household.
6. Sign in as a second test user and verify they cannot read the first user's household rows.

## Current limitations

- The current frontend has not yet been switched from local demo storage to Supabase Auth/data.
- No Supabase project is connected or deployed by this commit.
- No external website OAuth connections or browser automation worker is included yet.
- Sasha can list household data and create tasks, grocery items, reminders, calendar events, bill records, order-tracking records, maintenance items, laundry jobs, and home-organization notes. Bill and order records are tracking only. Sasha cannot buy things, make payments, send messages, or delete records.
