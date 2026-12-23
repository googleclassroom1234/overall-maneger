# Homely

A standalone household-management app. This repository is independent of SnowballzV2.

## Frontend

The current GitHub Pages frontend includes the responsive dashboard, navigation, quick-add interactions, and local demo persistence. It is still a frontend preview; it has not yet been wired to Supabase Auth or live database reads/writes.

## Sasha backend foundation

The repository now includes the first server-side backend foundation for **Sasha**, Homely's AI home manager:

- Supabase SQL migration for households, membership, tasks, groceries, reminders, calendar events, bill tracking, orders/returns, mail, maintenance, laundry, home organization, Sasha conversations, and message history.
- Row Level Security policies on every exposed table.
- Automatic private household creation when a new Supabase Auth user signs up.
- Supabase Edge Function at `supabase/functions/sasha/index.ts`.
- OpenAI Responses API tool calling for household data lookup and creation of household records across calendar, bills, groceries, orders, tasks, reminders, maintenance, laundry, and home organization.
- Secret templates and setup guide in `backend/SETUP.md`.

## Setup

Follow [backend/SETUP.md](backend/SETUP.md). Create a **new Homely Supabase project**; do not reuse Snowballz or SnowballzV2. Apply the SQL migration, add `OPENAI_API_KEY` as an Edge Function secret, and deploy the `sasha` function.

## Security

- OpenAI API keys and Supabase secret keys must stay server-side.
- The browser may use only the Supabase publishable key with RLS enabled.
- Sasha's Edge Function authenticates the signed-in user and uses that user's JWT for database operations.
- The first version does not make purchases, move money, pay bills, send emails, delete data, or automate external websites.

## Still to do

1. Create and configure the separate Homely Supabase project.
2. Wire the frontend to Supabase Auth and live household data.
3. Add the Sasha chat UI and invoke the deployed Edge Function.
4. Add approved website integrations/browser automation with explicit confirmation for consequential actions.

## Repository structure

- `index.html`, `styles.css`, `app.js` — frontend
- `supabase/migrations/` — database schema and RLS
- `supabase/functions/sasha/` — Sasha server-side AI endpoint
- `backend/SETUP.md` — setup and deployment instructions
