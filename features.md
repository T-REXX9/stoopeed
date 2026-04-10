# Features

Implemented in app:
- splash and welcome flow aligned to Stitch copy and styling
- terms acknowledgement gate before authentication
- sign in, sign up, and forgot-password UI flow
- protected navigation with session state
- chat list with search, pinned chats, unread badges, and timestamps
- conversation screen with text send, reply, edit, delete, reactions, typing state, read states, and per-chat drafts
- attachment cards for image, video, and file flows
- upload progress, download progress, expiring soon, and expired placeholder states
- contact discovery screen with recent and suggested operators
- saved messages self-chat
- profile/settings surface and about/credits screen
- admin moderation screen inspired by the Stitch `admin_screen` reference
- approval-gate screen for pending or banned accounts
- live Supabase Auth bootstrap using the connected `stoopeed` project
- live Supabase hydration for profiles, chats, messages, drafts, pins, reactions, and read receipts
- persisted text sends, draft saves, pin toggles, reaction toggles, edits, deletes, and read markers
- live admin RPC moderation for listing users plus approving or banning them

Deployed on Supabase:
- schema/migration for auth-linked profiles, chats, messages, attachments, reactions, reads, drafts, pinned chats, presence, and admin moderation
- edge function for attachment expiry cleanup
- scheduled expiry cleanup job in the project
- bootstrap-first-user admin role promotion and moderation RPCs

Not yet completed against a real backend:
- realtime subscriptions for chats/messages/presence
- storage upload/download using real buckets and signed access
- real attachment moderation and analytics surfaces beyond user approval/ban
