# Architecture

Repo type discovered:
- mixed repo with product references and Stitch outputs, but no pre-existing Flutter app

Implemented structure:
- `lib/core`: environment/bootstrap config
- `lib/theme`: design tokens and dark theme
- `lib/routing`: Go Router setup and protected redirects
- `lib/domain`: chat, user, attachment, and reaction models
- `lib/data`: seeded demo data for unauthenticated and fallback flows
- `lib/application`: Riverpod app controller for auth, Supabase hydration, chat state, drafts, reactions, and attachment progress
- `lib/features`: onboarding, auth, legal, chats, contacts, saved messages, settings, and about
- `lib/shared`: reusable scaffold, app bar, panels, chips, avatars, and progress UI

Runtime approach:
- Flutter app boots against the connected `stoopeed` Supabase project by default
- `SUPABASE_URL` and `SUPABASE_ANON_KEY` still remain overridable via `--dart-define`
- unauthenticated routes use seeded presentation data, but authenticated state hydrates from live Supabase tables
- `supabase/` contains the matching schema and expiry cleanup function that are already deployed to the project

Navigation map:
- `/splash` -> `/welcome` -> `/terms` -> `/auth` -> `/chats`
- protected routes: `/chats`, `/chat/:chatId`, `/contacts`, `/saved`, `/profile`, `/about`
- chat conversations preserve drafts, reactions, edit/delete actions, and mock attachment/reply UX while live text state persists to Supabase
