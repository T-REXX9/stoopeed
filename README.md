# StooPeed

Private cyberpunk messenger built with Flutter and connected to Supabase.

## What’s Here

- stitched Flutter UI for splash, welcome, auth, chats, conversation, contacts, saved messages, profile, about, and terms
- Riverpod app state for drafts, reactions, edits, deletes, typing, upload/download progress, and attachment expiry placeholders
- live Supabase Auth bootstrap plus persisted chats/messages for authenticated users
- deployed Supabase schema and expiry edge-function scaffolding in `/supabase`
- concise product and architecture notes in the root markdown files

## Run

```bash
flutter pub get
flutter run
```

The checked-in app already points at the `stoopeed` Supabase project. To override it with another project:

```bash
flutter run \
  --dart-define=SUPABASE_URL=your-project-url \
  --dart-define=SUPABASE_ANON_KEY=your-anon-key
```

Unauthenticated flows still use polished demo content. Once a real user signs in or signs up, the app hydrates profile/chat/message state from Supabase.
