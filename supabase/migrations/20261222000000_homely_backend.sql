-- Homely backend: household data, Sasha conversations, and row-level security.
create extension if not exists pgcrypto;

create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create table if not exists public.households (
  id uuid primary key default gen_random_uuid(),
  name text not null default 'My Home' check (char_length(name) between 1 and 80),
  created_by uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.household_members (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null default 'member' check (role in ('owner', 'admin', 'member')),
  created_at timestamptz not null default now(),
  unique (household_id, user_id)
);

create index if not exists household_members_user_id_idx on public.household_members(user_id);

create or replace function private.is_household_member(target_household_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.household_members m
    where m.household_id = target_household_id
      and m.user_id = (select auth.uid())
  );
$$;

create or replace function private.is_household_admin(target_household_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.household_members m
    where m.household_id = target_household_id
      and m.user_id = (select auth.uid())
      and m.role in ('owner', 'admin')
  );
$$;

revoke all on function private.is_household_member(uuid) from public;
revoke all on function private.is_household_admin(uuid) from public;
grant execute on function private.is_household_member(uuid) to authenticated;
grant execute on function private.is_household_admin(uuid) to authenticated;

-- Every new Homely signup receives a private household automatically.
create or replace function public.create_household_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_household_id uuid;
  display_name text;
begin
  display_name := coalesce(nullif(new.raw_user_meta_data ->> 'full_name', ''), 'My Home');
  insert into public.households (name, created_by)
  values (left(display_name || '''s Home', 80), new.id)
  returning id into new_household_id;

  insert into public.household_members (household_id, user_id, role)
  values (new_household_id, new.id, 'owner');

  return new;
end;
$$;

drop trigger if exists on_auth_user_created_create_household on auth.users;
create trigger on_auth_user_created_create_household
after insert on auth.users
for each row execute function public.create_household_for_new_user();

create table if not exists public.household_tasks (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 160),
  details text,
  due_at timestamptz,
  is_complete boolean not null default false,
  completed_at timestamptz,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.grocery_items (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 160),
  quantity text,
  notes text,
  is_checked boolean not null default false,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.household_reminders (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 160),
  notes text,
  remind_at timestamptz,
  is_done boolean not null default false,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.sasha_conversations (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  created_by uuid not null default auth.uid() references auth.users(id),
  title text not null default 'Chat with Sasha' check (char_length(title) between 1 and 120),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.sasha_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.sasha_conversations(id) on delete cascade,
  household_id uuid not null references public.households(id) on delete cascade,
  user_id uuid not null default auth.uid() references auth.users(id),
  role text not null check (role in ('user', 'assistant', 'tool')),
  content text not null,
  created_at timestamptz not null default now()
);

create index if not exists household_tasks_household_due_idx on public.household_tasks(household_id, due_at);
create index if not exists grocery_items_household_created_idx on public.grocery_items(household_id, created_at desc);
create index if not exists household_reminders_household_time_idx on public.household_reminders(household_id, remind_at);
create index if not exists sasha_messages_conversation_created_idx on public.sasha_messages(conversation_id, created_at);

create or replace function public.set_updated_at()
returns trigger language plpgsql set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists household_tasks_set_updated_at on public.household_tasks;
create trigger household_tasks_set_updated_at before update on public.household_tasks for each row execute function public.set_updated_at();
drop trigger if exists grocery_items_set_updated_at on public.grocery_items;
create trigger grocery_items_set_updated_at before update on public.grocery_items for each row execute function public.set_updated_at();
drop trigger if exists household_reminders_set_updated_at on public.household_reminders;
create trigger household_reminders_set_updated_at before update on public.household_reminders for each row execute function public.set_updated_at();
drop trigger if exists sasha_conversations_set_updated_at on public.sasha_conversations;
create trigger sasha_conversations_set_updated_at before update on public.sasha_conversations for each row execute function public.set_updated_at();

alter table public.households enable row level security;
alter table public.household_members enable row level security;
alter table public.household_tasks enable row level security;
alter table public.grocery_items enable row level security;
alter table public.household_reminders enable row level security;
alter table public.sasha_conversations enable row level security;
alter table public.sasha_messages enable row level security;

drop policy if exists "Members can view their household" on public.households;
create policy "Members can view their household" on public.households for select to authenticated using (private.is_household_member(id));
drop policy if exists "Admins can update their household" on public.households;
create policy "Admins can update their household" on public.households for update to authenticated using (private.is_household_admin(id)) with check (private.is_household_admin(id));

drop policy if exists "Members can view household membership" on public.household_members;
create policy "Members can view household membership" on public.household_members for select to authenticated using (private.is_household_member(household_id));

drop policy if exists "Members can read household tasks" on public.household_tasks;
create policy "Members can read household tasks" on public.household_tasks for select to authenticated using (private.is_household_member(household_id));
drop policy if exists "Members can add household tasks" on public.household_tasks;
create policy "Members can add household tasks" on public.household_tasks for insert to authenticated with check (private.is_household_member(household_id) and created_by = (select auth.uid()));
drop policy if exists "Members can update household tasks" on public.household_tasks;
create policy "Members can update household tasks" on public.household_tasks for update to authenticated using (private.is_household_member(household_id)) with check (private.is_household_member(household_id));
drop policy if exists "Members can delete household tasks" on public.household_tasks;
create policy "Members can delete household tasks" on public.household_tasks for delete to authenticated using (private.is_household_member(household_id));

drop policy if exists "Members can read groceries" on public.grocery_items;
create policy "Members can read groceries" on public.grocery_items for select to authenticated using (private.is_household_member(household_id));
drop policy if exists "Members can add groceries" on public.grocery_items;
create policy "Members can add groceries" on public.grocery_items for insert to authenticated with check (private.is_household_member(household_id) and created_by = (select auth.uid()));
drop policy if exists "Members can update groceries" on public.grocery_items;
create policy "Members can update groceries" on public.grocery_items for update to authenticated using (private.is_household_member(household_id)) with check (private.is_household_member(household_id));
drop policy if exists "Members can delete groceries" on public.grocery_items;
create policy "Members can delete groceries" on public.grocery_items for delete to authenticated using (private.is_household_member(household_id));

drop policy if exists "Members can read reminders" on public.household_reminders;
create policy "Members can read reminders" on public.household_reminders for select to authenticated using (private.is_household_member(household_id));
drop policy if exists "Members can add reminders" on public.household_reminders;
create policy "Members can add reminders" on public.household_reminders for insert to authenticated with check (private.is_household_member(household_id) and created_by = (select auth.uid()));
drop policy if exists "Members can update reminders" on public.household_reminders;
create policy "Members can update reminders" on public.household_reminders for update to authenticated using (private.is_household_member(household_id)) with check (private.is_household_member(household_id));
drop policy if exists "Members can delete reminders" on public.household_reminders;
create policy "Members can delete reminders" on public.household_reminders for delete to authenticated using (private.is_household_member(household_id));

drop policy if exists "Members can read Sasha conversations" on public.sasha_conversations;
create policy "Members can read Sasha conversations" on public.sasha_conversations for select to authenticated using (private.is_household_member(household_id));
drop policy if exists "Members can create Sasha conversations" on public.sasha_conversations;
create policy "Members can create Sasha conversations" on public.sasha_conversations for insert to authenticated with check (private.is_household_member(household_id) and created_by = (select auth.uid()));
drop policy if exists "Members can update Sasha conversations" on public.sasha_conversations;
create policy "Members can update Sasha conversations" on public.sasha_conversations for update to authenticated using (private.is_household_member(household_id)) with check (private.is_household_member(household_id));
drop policy if exists "Members can read Sasha messages" on public.sasha_messages;
create policy "Members can read Sasha messages" on public.sasha_messages for select to authenticated using (private.is_household_member(household_id));
drop policy if exists "Members can create Sasha messages" on public.sasha_messages;
create policy "Members can create Sasha messages" on public.sasha_messages for insert to authenticated with check (private.is_household_member(household_id) and user_id = (select auth.uid()));

grant select, update on public.households to authenticated;
grant select on public.household_members to authenticated;
grant select, insert, update, delete on public.household_tasks to authenticated;
grant select, insert, update, delete on public.grocery_items to authenticated;
grant select, insert, update, delete on public.household_reminders to authenticated;
grant select, insert, update on public.sasha_conversations to authenticated;
grant select, insert on public.sasha_messages to authenticated;


-- Remaining Homely sections: calendar, bills, orders, mail, maintenance,
-- laundry, and household organization. Money is tracked, never moved.
create table if not exists public.household_events (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 160),
  details text,
  location text,
  starts_at timestamptz not null,
  ends_at timestamptz,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at is null or ends_at >= starts_at)
);

create table if not exists public.household_bills (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  name text not null check (char_length(name) between 1 and 160),
  amount numeric(12,2) check (amount is null or amount >= 0),
  currency text not null default 'USD' check (currency ~ '^[A-Z]{3}$'),
  due_at timestamptz,
  is_paid boolean not null default false,
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.household_orders (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  item_name text not null check (char_length(item_name) between 1 and 160),
  retailer text,
  tracking_number text,
  status text not null default 'ordered' check (status in ('ordered','shipped','delivered','return_started','returned','cancelled')),
  return_by timestamptz,
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.household_mail (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 160),
  sender text,
  received_at timestamptz,
  needs_response boolean not null default false,
  notes text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.maintenance_items (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 160),
  details text,
  due_at timestamptz,
  status text not null default 'planned' check (status in ('planned','scheduled','in_progress','done')),
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.laundry_jobs (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 160),
  notes text,
  scheduled_for timestamptz,
  status text not null default 'pending' check (status in ('pending','washing','drying','folding','done')),
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.home_notes (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references public.households(id) on delete cascade,
  title text not null check (char_length(title) between 1 and 160),
  body text,
  room text,
  created_by uuid not null default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists household_events_household_start_idx on public.household_events(household_id, starts_at);
create index if not exists household_bills_household_due_idx on public.household_bills(household_id, due_at);
create index if not exists household_orders_household_status_idx on public.household_orders(household_id, status);
create index if not exists household_mail_household_received_idx on public.household_mail(household_id, received_at);
create index if not exists maintenance_items_household_due_idx on public.maintenance_items(household_id, due_at);
create index if not exists laundry_jobs_household_schedule_idx on public.laundry_jobs(household_id, scheduled_for);
create index if not exists home_notes_household_room_idx on public.home_notes(household_id, room);

alter table public.household_events enable row level security;
alter table public.household_bills enable row level security;
alter table public.household_orders enable row level security;
alter table public.household_mail enable row level security;
alter table public.maintenance_items enable row level security;
alter table public.laundry_jobs enable row level security;
alter table public.home_notes enable row level security;

create policy "Members manage household events" on public.household_events for all to authenticated
using (private.is_household_member(household_id))
with check (private.is_household_member(household_id));
create policy "Members manage household bills" on public.household_bills for all to authenticated
using (private.is_household_member(household_id))
with check (private.is_household_member(household_id));
create policy "Members manage household orders" on public.household_orders for all to authenticated
using (private.is_household_member(household_id))
with check (private.is_household_member(household_id));
create policy "Members manage household mail" on public.household_mail for all to authenticated
using (private.is_household_member(household_id))
with check (private.is_household_member(household_id));
create policy "Members manage maintenance items" on public.maintenance_items for all to authenticated
using (private.is_household_member(household_id))
with check (private.is_household_member(household_id));
create policy "Members manage laundry jobs" on public.laundry_jobs for all to authenticated
using (private.is_household_member(household_id))
with check (private.is_household_member(household_id));
create policy "Members manage home notes" on public.home_notes for all to authenticated
using (private.is_household_member(household_id))
with check (private.is_household_member(household_id));

drop trigger if exists household_events_set_updated_at on public.household_events;
create trigger household_events_set_updated_at before update on public.household_events for each row execute function public.set_updated_at();
drop trigger if exists household_bills_set_updated_at on public.household_bills;
create trigger household_bills_set_updated_at before update on public.household_bills for each row execute function public.set_updated_at();
drop trigger if exists household_orders_set_updated_at on public.household_orders;
create trigger household_orders_set_updated_at before update on public.household_orders for each row execute function public.set_updated_at();
drop trigger if exists household_mail_set_updated_at on public.household_mail;
create trigger household_mail_set_updated_at before update on public.household_mail for each row execute function public.set_updated_at();
drop trigger if exists maintenance_items_set_updated_at on public.maintenance_items;
create trigger maintenance_items_set_updated_at before update on public.maintenance_items for each row execute function public.set_updated_at();
drop trigger if exists laundry_jobs_set_updated_at on public.laundry_jobs;
create trigger laundry_jobs_set_updated_at before update on public.laundry_jobs for each row execute function public.set_updated_at();
drop trigger if exists home_notes_set_updated_at on public.home_notes;
create trigger home_notes_set_updated_at before update on public.home_notes for each row execute function public.set_updated_at();

grant select, insert, update, delete on public.household_events to authenticated;
grant select, insert, update, delete on public.household_bills to authenticated;
grant select, insert, update, delete on public.household_orders to authenticated;
grant select, insert, update, delete on public.household_mail to authenticated;
grant select, insert, update, delete on public.maintenance_items to authenticated;
grant select, insert, update, delete on public.laundry_jobs to authenticated;
grant select, insert, update, delete on public.home_notes to authenticated;
