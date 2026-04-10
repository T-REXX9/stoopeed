create extension if not exists pgcrypto;
create extension if not exists pg_net;
create extension if not exists pg_cron;

create or replace function public.handle_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = timezone('utc', now());
  return new;
end;
$$;

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  username text not null unique,
  display_name text not null,
  bio text,
  avatar_path text,
  presence_status text not null default 'offline' check (presence_status in ('online', 'away', 'offline')),
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.chats (
  id uuid primary key default gen_random_uuid(),
  chat_type text not null default 'direct' check (chat_type in ('direct', 'saved')),
  title text,
  created_by uuid not null references public.profiles (id) on delete cascade,
  saved_owner_id uuid references public.profiles (id) on delete cascade,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.chat_members (
  chat_id uuid not null references public.chats (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  joined_at timestamptz not null default timezone('utc', now()),
  primary key (chat_id, user_id)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  chat_id uuid not null references public.chats (id) on delete cascade,
  sender_id uuid not null references public.profiles (id) on delete cascade,
  body text not null default '',
  reply_to_message_id uuid references public.messages (id) on delete set null,
  edited_at timestamptz,
  deleted_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.attachments (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null references public.messages (id) on delete cascade,
  bucket_name text not null default 'attachments-private',
  storage_path text not null unique,
  kind text not null check (kind in ('image', 'video', 'file')),
  original_filename text not null,
  mime_type text,
  size_bytes bigint not null,
  width integer,
  height integer,
  duration_ms integer,
  metadata jsonb not null default '{}'::jsonb,
  availability_status text not null default 'available' check (availability_status in ('available', 'expired', 'failed')),
  uploaded_at timestamptz not null default timezone('utc', now()),
  expires_at timestamptz not null,
  expired_at timestamptz,
  created_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create table if not exists public.message_reactions (
  message_id uuid not null references public.messages (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  emoji text not null,
  created_at timestamptz not null default timezone('utc', now()),
  primary key (message_id, user_id, emoji)
);

create table if not exists public.message_reads (
  message_id uuid not null references public.messages (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  read_at timestamptz not null default timezone('utc', now()),
  primary key (message_id, user_id)
);

create table if not exists public.message_drafts (
  chat_id uuid not null references public.chats (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  draft_body text not null default '',
  updated_at timestamptz not null default timezone('utc', now()),
  primary key (chat_id, user_id)
);

create table if not exists public.pinned_chats (
  chat_id uuid not null references public.chats (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  pinned_order integer not null default 0,
  created_at timestamptz not null default timezone('utc', now()),
  primary key (chat_id, user_id)
);

create table if not exists public.user_presence (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  status text not null default 'offline' check (status in ('online', 'away', 'offline')),
  last_seen_at timestamptz not null default timezone('utc', now()),
  updated_at timestamptz not null default timezone('utc', now())
);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  generated_username text;
  saved_chat_id uuid;
begin
  generated_username := coalesce(
    nullif(new.raw_user_meta_data ->> 'username', ''),
    regexp_replace(split_part(coalesce(new.email, 'operator'), '@', 1), '[^a-zA-Z0-9_]', '_', 'g') || '_' || substring(new.id::text, 1, 8)
  );

  insert into public.profiles (
    id,
    username,
    display_name,
    bio,
    presence_status
  )
  values (
    new.id,
    lower(generated_username),
    coalesce(nullif(new.raw_user_meta_data ->> 'display_name', ''), lower(generated_username)),
    'Authenticated Supabase operator linked to the StooPeed project.',
    'online'
  )
  on conflict (id) do nothing;

  insert into public.user_presence (user_id, status)
  values (new.id, 'online')
  on conflict (user_id) do nothing;

  insert into public.chats (chat_type, title, created_by, saved_owner_id)
  values ('saved', 'Saved Messages', new.id, new.id)
  returning id into saved_chat_id;

  insert into public.chat_members (chat_id, user_id)
  values (saved_chat_id, new.id)
  on conflict do nothing;

  return new;
end;
$$;

create index if not exists idx_messages_chat_created_at
  on public.messages (chat_id, created_at desc);

create index if not exists idx_attachments_expires_at
  on public.attachments (availability_status, expires_at);

create index if not exists idx_profiles_username
  on public.profiles (username);

create or replace view public.chat_message_previews as
select
  c.id as chat_id,
  m.id as latest_message_id,
  m.body as latest_body,
  m.created_at as latest_message_at
from public.chats c
left join lateral (
  select id, body, created_at
  from public.messages
  where chat_id = c.id
  order by created_at desc
  limit 1
) m on true;

drop trigger if exists profiles_updated_at on public.profiles;
create trigger profiles_updated_at
before update on public.profiles
for each row execute function public.handle_updated_at();

drop trigger if exists chats_updated_at on public.chats;
create trigger chats_updated_at
before update on public.chats
for each row execute function public.handle_updated_at();

drop trigger if exists messages_updated_at on public.messages;
create trigger messages_updated_at
before update on public.messages
for each row execute function public.handle_updated_at();

drop trigger if exists attachments_updated_at on public.attachments;
create trigger attachments_updated_at
before update on public.attachments
for each row execute function public.handle_updated_at();

drop trigger if exists presence_updated_at on public.user_presence;
create trigger presence_updated_at
before update on public.user_presence
for each row execute function public.handle_updated_at();

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.chats enable row level security;
alter table public.chat_members enable row level security;
alter table public.messages enable row level security;
alter table public.attachments enable row level security;
alter table public.message_reactions enable row level security;
alter table public.message_reads enable row level security;
alter table public.message_drafts enable row level security;
alter table public.pinned_chats enable row level security;
alter table public.user_presence enable row level security;

create or replace function public.is_chat_member(target_chat uuid)
returns boolean
language sql
stable
as $$
  select exists (
    select 1
    from public.chat_members cm
    where cm.chat_id = target_chat
      and cm.user_id = auth.uid()
  );
$$;

create policy "profiles_self_or_member"
on public.profiles
for select
using (
  id = auth.uid()
  or exists (
    select 1
    from public.chat_members cm_self
    join public.chat_members cm_target on cm_self.chat_id = cm_target.chat_id
    where cm_self.user_id = auth.uid()
      and cm_target.user_id = profiles.id
  )
);

create policy "profiles_self_update"
on public.profiles
for update
using (id = auth.uid())
with check (id = auth.uid());

create policy "profiles_self_insert"
on public.profiles
for insert
with check (id = auth.uid());

create policy "chat_members_read_own_chats"
on public.chat_members
for select
using (public.is_chat_member(chat_id));

create policy "chats_read_members"
on public.chats
for select
using (public.is_chat_member(id));

create policy "messages_read_members"
on public.messages
for select
using (public.is_chat_member(chat_id));

create policy "messages_insert_members"
on public.messages
for insert
with check (
  sender_id = auth.uid()
  and public.is_chat_member(chat_id)
);

create policy "messages_update_sender"
on public.messages
for update
using (sender_id = auth.uid())
with check (sender_id = auth.uid());

create policy "attachments_read_members"
on public.attachments
for select
using (
  exists (
    select 1
    from public.messages m
    where m.id = attachments.message_id
      and public.is_chat_member(m.chat_id)
  )
);

create policy "attachments_insert_sender"
on public.attachments
for insert
with check (
  exists (
    select 1
    from public.messages m
    where m.id = attachments.message_id
      and m.sender_id = auth.uid()
  )
);

create policy "reactions_read_members"
on public.message_reactions
for select
using (
  exists (
    select 1
    from public.messages m
    where m.id = message_reactions.message_id
      and public.is_chat_member(m.chat_id)
  )
);

create policy "reactions_write_self"
on public.message_reactions
for all
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy "reads_read_members"
on public.message_reads
for select
using (
  exists (
    select 1
    from public.messages m
    where m.id = message_reads.message_id
      and public.is_chat_member(m.chat_id)
  )
);

create policy "reads_write_self"
on public.message_reads
for insert
with check (user_id = auth.uid());

create policy "drafts_self"
on public.message_drafts
for all
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy "pins_self"
on public.pinned_chats
for all
using (user_id = auth.uid())
with check (user_id = auth.uid());

create policy "presence_read_members"
on public.user_presence
for select
using (
  user_id = auth.uid()
  or exists (
    select 1
    from public.chat_members cm_self
    join public.chat_members cm_target on cm_self.chat_id = cm_target.chat_id
    where cm_self.user_id = auth.uid()
      and cm_target.user_id = user_presence.user_id
  )
);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'attachments-private',
  'attachments-private',
  false,
  null,
  array['image/*', 'video/*', 'application/pdf', 'application/zip', 'application/octet-stream']
)
on conflict (id) do nothing;

create policy "attachment_objects_select"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'attachments-private'
  and exists (
    select 1
    from public.attachments a
    join public.messages m on m.id = a.message_id
    join public.chat_members cm on cm.chat_id = m.chat_id
    where a.storage_path = storage.objects.name
      and cm.user_id = auth.uid()
  )
);

create policy "attachment_objects_insert"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'attachments-private'
);

create policy "attachment_objects_update_owner"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'attachments-private'
  and owner = auth.uid()
)
with check (
  bucket_id = 'attachments-private'
);

create policy "attachment_objects_delete_sender"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'attachments-private'
  and exists (
    select 1
    from public.attachments a
    join public.messages m on m.id = a.message_id
    where a.storage_path = storage.objects.name
      and m.sender_id = auth.uid()
  )
);

create or replace function public.schedule_attachment_cleanup(
  project_url text,
  auth_bearer text,
  schedule_expression text default '0 * * * *'
)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  existing_job_id bigint;
  scheduled_job_id bigint;
begin
  select jobid
  into existing_job_id
  from cron.job
  where jobname = 'stoopeed-expire-attachments';

  if existing_job_id is not null then
    perform cron.unschedule(existing_job_id);
  end if;

  select cron.schedule(
    'stoopeed-expire-attachments',
    schedule_expression,
    format(
      $job$
      select net.http_post(
        url := %1$L || '/functions/v1/expire-attachments',
        headers := jsonb_build_object(
          'Content-Type', 'application/json',
          'Authorization', 'Bearer ' || %2$L
        ),
        body := jsonb_build_object('trigger', 'pg_cron', 'scheduled_at', now()),
        timeout_milliseconds := 10000
      );
      $job$,
      project_url,
      auth_bearer
    )
  )
  into scheduled_job_id;

  return scheduled_job_id;
end;
$$;
