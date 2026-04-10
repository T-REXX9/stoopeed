alter table public.profiles
  add column if not exists account_role text not null default 'member',
  add column if not exists approval_status text not null default 'pending',
  add column if not exists approved_at timestamptz,
  add column if not exists approved_by uuid references public.profiles (id) on delete set null,
  add column if not exists banned_at timestamptz,
  add column if not exists banned_by uuid references public.profiles (id) on delete set null,
  add column if not exists ban_reason text;

do $$
begin
  alter table public.profiles
    add constraint profiles_account_role_check
    check (account_role in ('member', 'admin'));
exception
  when duplicate_object then null;
end
$$;

do $$
begin
  alter table public.profiles
    add constraint profiles_approval_status_check
    check (approval_status in ('pending', 'approved', 'banned'));
exception
  when duplicate_object then null;
end
$$;

create index if not exists idx_profiles_moderation_state
  on public.profiles (approval_status, account_role, created_at desc);

create or replace function public.is_admin_user(target_user uuid default null)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = coalesce(target_user, (select auth.uid()))
      and p.account_role = 'admin'
      and p.approval_status = 'approved'
  );
$$;

create or replace function public.is_approved_user(target_user uuid default null)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = coalesce(target_user, (select auth.uid()))
      and p.approval_status = 'approved'
  );
$$;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  generated_username text;
  saved_chat_id uuid;
  is_bootstrap_admin boolean;
begin
  generated_username := coalesce(
    nullif(new.raw_user_meta_data ->> 'username', ''),
    regexp_replace(split_part(coalesce(new.email, 'operator'), '@', 1), '[^a-zA-Z0-9_]', '_', 'g') || '_' || substring(new.id::text, 1, 8)
  );

  select count(*) = 1
  into is_bootstrap_admin
  from auth.users
  where deleted_at is null;

  insert into public.profiles (
    id,
    username,
    display_name,
    bio,
    presence_status,
    account_role,
    approval_status,
    approved_at
  )
  values (
    new.id,
    lower(generated_username),
    coalesce(nullif(new.raw_user_meta_data ->> 'display_name', ''), lower(generated_username)),
    case
      when is_bootstrap_admin then 'Primary administrator for the StooPeed network.'
      else 'Awaiting administrator approval before entering the encrypted network.'
    end,
    'online',
    case when is_bootstrap_admin then 'admin' else 'member' end,
    case when is_bootstrap_admin then 'approved' else 'pending' end,
    case when is_bootstrap_admin then timezone('utc', now()) else null end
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

update public.profiles
set approval_status = 'approved',
    approved_at = coalesce(approved_at, created_at)
where approval_status is null;

with bootstrap_admin as (
  select id
  from public.profiles
  order by created_at asc
  limit 1
)
update public.profiles p
set account_role = 'admin',
    approval_status = 'approved',
    approved_at = coalesce(p.approved_at, timezone('utc', now()))
from bootstrap_admin
where p.id = bootstrap_admin.id
  and not exists (
    select 1
    from public.profiles existing_admin
    where existing_admin.account_role = 'admin'
  );

create or replace function public.admin_list_users()
returns table (
  user_id uuid,
  username text,
  display_name text,
  email text,
  account_role text,
  approval_status text,
  ban_reason text,
  created_at timestamptz,
  approved_at timestamptz,
  banned_at timestamptz,
  last_sign_in_at timestamptz
)
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if not public.is_admin_user() then
    raise exception 'insufficient privileges';
  end if;

  return query
  select
    p.id,
    p.username,
    p.display_name,
    coalesce(u.email, '')::text,
    p.account_role::text,
    p.approval_status::text,
    p.ban_reason::text,
    p.created_at,
    p.approved_at,
    p.banned_at,
    u.last_sign_in_at
  from public.profiles p
  left join auth.users u on u.id = p.id
  where u.deleted_at is null or u.id is null
  order by
    case p.approval_status
      when 'pending' then 0
      when 'approved' then 1
      else 2
    end,
    p.created_at desc;
end;
$$;

create or replace function public.admin_update_user_access(
  target_user uuid,
  next_status text,
  reason text default null
)
returns table (
  user_id uuid,
  approval_status text,
  account_role text
)
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  target_role text;
  remaining_admins integer;
begin
  if not public.is_admin_user() then
    raise exception 'insufficient privileges';
  end if;

  if next_status not in ('approved', 'banned') then
    raise exception 'unsupported moderation status: %', next_status;
  end if;

  select p.account_role
  into target_role
  from public.profiles p
  where p.id = target_user;

  if target_role is null then
    raise exception 'target user not found';
  end if;

  if target_user = (select auth.uid()) and next_status = 'banned' then
    raise exception 'you cannot ban your own account';
  end if;

  if target_role = 'admin' and next_status = 'banned' then
    select count(*)
    into remaining_admins
    from public.profiles p
    where p.account_role = 'admin'
      and p.approval_status = 'approved'
      and p.id <> target_user;

    if remaining_admins = 0 then
      raise exception 'cannot ban the last approved admin';
    end if;
  end if;

  if next_status = 'approved' then
    update public.profiles
    set approval_status = 'approved',
        approved_at = timezone('utc', now()),
        approved_by = (select auth.uid()),
        banned_at = null,
        banned_by = null,
        ban_reason = null
    where id = target_user;

    update auth.users
    set banned_until = null,
        updated_at = timezone('utc', now())
    where id = target_user;
  else
    update public.profiles
    set approval_status = 'banned',
        banned_at = timezone('utc', now()),
        banned_by = (select auth.uid()),
        ban_reason = coalesce(nullif(reason, ''), 'Banned by administrator.')
    where id = target_user;

    update auth.users
    set banned_until = 'infinity',
        updated_at = timezone('utc', now())
    where id = target_user;
  end if;

  return query
  select p.id, p.approval_status, p.account_role
  from public.profiles p
  where p.id = target_user;
end;
$$;

grant execute on function public.admin_list_users() to authenticated;
grant execute on function public.admin_update_user_access(uuid, text, text) to authenticated;

drop policy if exists "profiles_self_or_member" on public.profiles;
create policy "profiles_self_member_or_admin"
on public.profiles
for select
using (
  public.is_admin_user()
  or id = (select auth.uid())
  or exists (
    select 1
    from public.chat_members cm_self
    join public.chat_members cm_target on cm_self.chat_id = cm_target.chat_id
    where cm_self.user_id = (select auth.uid())
      and cm_target.user_id = profiles.id
  )
);

drop policy if exists "chat_members_read_own_chats" on public.chat_members;
create policy "chat_members_read_own_chats"
on public.chat_members
for select
using (public.is_approved_user() and public.is_chat_member(chat_id));

drop policy if exists "chats_read_members" on public.chats;
create policy "chats_read_members"
on public.chats
for select
using (public.is_approved_user() and public.is_chat_member(id));

drop policy if exists "messages_read_members" on public.messages;
create policy "messages_read_members"
on public.messages
for select
using (public.is_approved_user() and public.is_chat_member(chat_id));

drop policy if exists "messages_insert_members" on public.messages;
create policy "messages_insert_members"
on public.messages
for insert
with check (
  public.is_approved_user()
  and sender_id = (select auth.uid())
  and public.is_chat_member(chat_id)
);

drop policy if exists "messages_update_sender" on public.messages;
create policy "messages_update_sender"
on public.messages
for update
using (public.is_approved_user() and sender_id = (select auth.uid()))
with check (public.is_approved_user() and sender_id = (select auth.uid()));

drop policy if exists "attachments_read_members" on public.attachments;
create policy "attachments_read_members"
on public.attachments
for select
using (
  public.is_approved_user()
  and exists (
    select 1
    from public.messages m
    where m.id = attachments.message_id
      and public.is_chat_member(m.chat_id)
  )
);

drop policy if exists "attachments_insert_sender" on public.attachments;
create policy "attachments_insert_sender"
on public.attachments
for insert
with check (
  public.is_approved_user()
  and exists (
    select 1
    from public.messages m
    where m.id = attachments.message_id
      and m.sender_id = (select auth.uid())
  )
);

drop policy if exists "reactions_read_members" on public.message_reactions;
create policy "reactions_read_members"
on public.message_reactions
for select
using (
  public.is_approved_user()
  and exists (
    select 1
    from public.messages m
    where m.id = message_reactions.message_id
      and public.is_chat_member(m.chat_id)
  )
);

drop policy if exists "reactions_write_self" on public.message_reactions;
create policy "reactions_write_self"
on public.message_reactions
for all
using (public.is_approved_user() and user_id = (select auth.uid()))
with check (public.is_approved_user() and user_id = (select auth.uid()));

drop policy if exists "reads_read_members" on public.message_reads;
create policy "reads_read_members"
on public.message_reads
for select
using (
  public.is_approved_user()
  and exists (
    select 1
    from public.messages m
    where m.id = message_reads.message_id
      and public.is_chat_member(m.chat_id)
  )
);

drop policy if exists "reads_write_self" on public.message_reads;
create policy "reads_write_self"
on public.message_reads
for insert
with check (public.is_approved_user() and user_id = (select auth.uid()));

drop policy if exists "drafts_self" on public.message_drafts;
create policy "drafts_self"
on public.message_drafts
for all
using (public.is_approved_user() and user_id = (select auth.uid()))
with check (public.is_approved_user() and user_id = (select auth.uid()));

drop policy if exists "pins_self" on public.pinned_chats;
create policy "pins_self"
on public.pinned_chats
for all
using (public.is_approved_user() and user_id = (select auth.uid()))
with check (public.is_approved_user() and user_id = (select auth.uid()));

drop policy if exists "presence_read_members" on public.user_presence;
create policy "presence_read_members"
on public.user_presence
for select
using (
  public.is_admin_user()
  or (
    public.is_approved_user()
    and (
      user_id = (select auth.uid())
      or exists (
        select 1
        from public.chat_members cm_self
        join public.chat_members cm_target on cm_self.chat_id = cm_target.chat_id
        where cm_self.user_id = (select auth.uid())
          and cm_target.user_id = user_presence.user_id
      )
    )
  )
);
