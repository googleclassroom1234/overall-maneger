# Homely

A standalone household-management app frontend. This repository is independent of SnowballzV2.

## Preview

Open `index.html` in a browser, or enable GitHub Pages from the repository's **Settings → Pages** and deploy from the `main` branch / root folder.

## What's included

- Responsive household dashboard
- Sidebar navigation for calendar, reminders, payments, groceries, orders and returns, mail, maintenance, laundry, responsibilities, organization, and settings
- Quick-add modal for tasks, grocery items, and reminders
- Working grocery list and task completion interactions
- Local demo persistence using browser localStorage
- Mobile navigation and toast feedback

## Current status

This is the frontend foundation and interactive local demo. Dashboard payment, order, mail, calendar, maintenance, laundry, and organization data are currently sample/placeholder content. The app does not yet connect to Supabase or an AI provider.

## Planned backend

The next phase can connect a separate Supabase project for authentication, household membership, database records, and realtime updates. Any OpenAI integration should run through a server-side function; API keys must never be placed in browser JavaScript.

## Files

- `index.html` — app structure
- `styles.css` — responsive visual system
- `app.js` — navigation and demo interactions
