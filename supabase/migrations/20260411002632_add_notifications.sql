-- Notifications table for contact requests and other events
create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  type text not null check (type in ('contact_request', 'message', 'system')),
  title text not null,
  message text not null,
  related_user_id uuid references public.profiles (id) on delete set null,
  data jsonb default '{}'::jsonb,
  read boolean not null default false,
  read_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

-- Index for fetching unread notifications
create index if not exists idx_notifications_user_read
  on public.notifications (user_id, read, created_at desc);

-- Enable RLS
alter table public.notifications enable row level security;

-- RLS Policies - users can only see their own notifications
create policy "notifications_user_read" on public.notifications
  for select using (user_id = auth.uid());

create policy "notifications_user_insert" on public.notifications
  for insert with check (user_id = auth.uid());

create policy "notifications_user_update" on public.notifications
  for update using (user_id = auth.uid());

create policy "notifications_user_delete" on public.notifications
  for delete using (user_id = auth.uid());
