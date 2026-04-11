-- App updates table for over-the-air (OTA) update management
create table if not exists public.app_updates (
  id uuid primary key default gen_random_uuid(),
  version text not null unique,
  build_number integer not null,
  release_type text not null default 'patch' check (release_type in ('major', 'minor', 'patch', 'critical')),
  platform text not null check (platform in ('android', 'ios', 'all')),
  description text not null,
  changelog text,
  download_url text not null,
  file_size_bytes bigint not null,
  file_hash text,
  is_mandatory boolean not null default false,
  min_app_version text,
  max_app_version text,
  rollout_percentage integer not null default 100 check (rollout_percentage >= 0 and rollout_percentage <= 100),
  is_active boolean not null default true,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  created_by uuid not null references public.profiles (id) on delete set null
);

-- Track which users have received/installed updates
create table if not exists public.app_update_logs (
  id uuid primary key default gen_random_uuid(),
  update_id uuid not null references public.app_updates (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  status text not null default 'available' check (status in ('available', 'downloading', 'downloaded', 'installed', 'failed', 'skipped')),
  downloaded_at timestamptz,
  installed_at timestamptz,
  error_message text,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now()),
  unique (update_id, user_id)
);

-- Add index for checking updates
create index if not exists idx_app_updates_active_platform
  on public.app_updates (is_active, platform, created_at desc);

create index if not exists idx_app_update_logs_user
  on public.app_update_logs (user_id, created_at desc);

-- Enable RLS
alter table public.app_updates enable row level security;
alter table public.app_update_logs enable row level security;

-- RLS Policies for app_updates (public read, admin write)
create policy "app_updates_public_read" on public.app_updates
  for select using (is_active = true);

create policy "app_updates_admin_write" on public.app_updates
  for insert with check (
    exists (
      select 1 from public.profiles
      where id = auth.uid() and account_role = 'admin'
    )
  );

create policy "app_updates_admin_update" on public.app_updates
  for update using (
    exists (
      select 1 from public.profiles
      where id = auth.uid() and account_role = 'admin'
    )
  );

-- RLS Policies for app_update_logs (users can read/write their own)
create policy "app_update_logs_user_read" on public.app_update_logs
  for select using (user_id = auth.uid());

create policy "app_update_logs_user_insert" on public.app_update_logs
  for insert with check (user_id = auth.uid());

create policy "app_update_logs_user_update" on public.app_update_logs
  for update using (user_id = auth.uid());
