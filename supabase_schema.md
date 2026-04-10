# Supabase Schema

Primary tables:
- `public.profiles`: auth-linked user identity, username, display name, bio, presence, account role, approval status, and ban metadata
- `public.chats`: 1-to-1 chat containers and saved-messages self-chat
- `public.chat_members`: chat membership and join metadata
- `public.messages`: message body, reply target, edit/delete timestamps, sender
- `public.attachments`: original file metadata, storage path, expiry fields, availability state
- `public.message_reactions`: emoji reactions per message and user
- `public.message_reads`: seen/read state per user and message
- `public.message_drafts`: per-user draft text per chat
- `public.pinned_chats`: per-user pinned chat ordering
- `public.user_presence`: optional lightweight presence shadow table

Moderation additions:
- first created auth user is auto-promoted to `account_role = 'admin'` and `approval_status = 'approved'`
- later sign-ups default to `approval_status = 'pending'`
- `public.admin_list_users()`: admin-only RPC for user roster and approval metadata
- `public.admin_update_user_access(...)`: admin-only RPC to approve or ban users and mirror bans into `auth.users.banned_until`

Attachment expiry flow:
1. upload original asset to private Storage bucket `attachments-private`
2. insert `attachments` row with `expires_at = uploaded_at + interval '5 days'`
3. store original filename, size, mime type, and optional width/height/duration metadata
4. scheduled edge function queries expired rows that are still marked `available`
5. edge function deletes the underlying Storage object
6. attachment row is updated to `availability_status = 'expired'` with `expired_at = now()`
7. messages remain visible, but UI renders expired placeholder state

Security model:
- RLS enabled on all chat data tables
- only approved users may access chats where they are a member
- attachment metadata follows message/chat membership rules
- storage bucket is private and should use signed or authenticated access only
- admins may inspect moderation data through explicit RPCs rather than broad table access
