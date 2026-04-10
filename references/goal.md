# StooPeed — Goal Document

## Project Overview

**StooPeed** is a private, Telegram-inspired messaging application built for personal use. It is designed to provide fast, modern, real-time communication with a distinct **cyberpunk minimal** identity.

The app is not intended for public release. It is meant for a limited set of approved users and should feel exclusive, controlled, polished, and highly usable.

The primary technical and product focus is:

* clean real-time messaging
* original-quality file sharing
* temporary media retention
* premium futuristic UI
* strong privacy-oriented private-use positioning

---

## Core Product Vision

StooPeed should feel like a **private premium messenger** with:

* Telegram-like usability
* a unique cyberpunk minimal visual identity
* original-quality media transfer
* temporary attachment storage
* smooth and responsive Flutter experience

The app should prioritize practicality over feature bloat. It must be designed for actual day-to-day use, not just concept-level presentation.

---

## Primary Goal

Build a **Flutter + Supabase** messaging app called **StooPeed** that supports private one-to-one communication, real-time messaging, and original-quality temporary file sharing, wrapped in a polished cyberpunk minimal design system.

---

## Key Identity Rules

### App Name

* **StooPeed**

### Credits

* Display **MelsonBacuen** in the app
* Preferred wording:

  * **Created by MelsonBacuen**

### Positioning

* private platform
* not intended for public use
* selective access only
* use is a privilege, not a right

---

## Core Functional Requirements

### Messaging

The app must support:

* one-to-one chat
* real-time text messaging
* read/seen status
* typing indicator
* online/offline presence
* reply to message
* reactions
* edit own message
* delete own message
* saved messages / self-chat
* pinned chats
* message search
* drafts per conversation

### Attachments

The app must support sending:

* images
* videos
* files/documents

Attachment handling rules:

* files must be uploaded and delivered in **original quality**
* no compression
* no resizing
* no transcoding
* original metadata should be preserved where possible
* attachment UI should show useful metadata such as file name, size, and quality/resolution when available

### Temporary Retention Rule

All attachments must:

* automatically expire after **5 days**
* be deleted from Supabase Storage after expiry
* be marked unavailable in the database after expiry
* remain visible as expired placeholders in chat history after deletion

Messages may remain visible, but expired attachments must show a clear state such as:

* **Expired**
* **File expired**
* **Unavailable after 5 days**

### Upload and Download States

The UI should support:

* upload progress
* download progress
* failed upload state
* retry sending
* retry download
* expired file state

---

## Technical Stack

### Frontend

* **Flutter**
* **Dart**

### State Management

* **Riverpod**

### Navigation

* **Go Router**

### Backend

* **Supabase**

  * Supabase Auth
  * Postgres database
  * Realtime
  * Storage
  * Edge Functions
  * Cron / scheduled cleanup

### Local Storage / Cache

* **Isar** preferred for local persistence and caching

---

## Recommended Architecture

### App Layers

* **presentation**
* **application**
* **domain**
* **data**

### Suggested Responsibilities

#### presentation

* screens
* widgets
* theme
* UI states

#### application

* providers
* controllers
* use cases
* orchestration logic

#### domain

* entities
* models
* repository contracts
* business rules

#### data

* Supabase services
* local cache services
* repository implementations
* file upload services
* realtime listeners

---

## Storage and Expiry Design

### Storage Rules

* use **private Supabase Storage buckets**
* do not expose attachments as permanently public files
* use authenticated access or signed URLs

### Expiry Flow

1. user uploads original file
2. system stores file in private Supabase Storage
3. system creates attachment record in database
4. `expires_at` is set to `created_at + 5 days`
5. scheduled cleanup job runs periodically
6. expired files are deleted from Storage
7. attachment records are marked expired/unavailable
8. chat UI shows expired placeholder

### Cleanup Mechanism

Preferred approach:

* **Supabase Cron + Edge Function**

The cleanup system should be designed to support future retention rules by file type if needed.

---

## Design Direction

### Theme

* **cyberpunk minimal**

### Visual Characteristics

* dark futuristic interface
* minimal layout
* premium messenger feel
* subtle neon accents
* clean hierarchy
* restrained glow effects
* elegant rounded corners
* matte dark panels
* readable typography
* implementation-friendly design

### Avoid

* noisy cyberpunk visuals
* excessive glow
* rainbow-heavy styling
* gamer-style clutter
* low readability
* overdesigned sci-fi panels

### Color Direction

* near-black
* charcoal
* graphite
* deep navy-black
* neon cyan accents
* electric blue accents
* subtle violet accents
* controlled amber/red warning states for expiring files

### UX Direction

* Telegram-inspired usability
* mobile-first
* highly readable
* smooth and modern
* premium dark theme first
* practical, not gimmicky

---

## Required Screens

The design and implementation should cover at minimum:

* splash screen
* welcome / onboarding screen
* sign in
* sign up
* forgot password
* chat list screen
* new chat / contact search screen
* main conversation screen
* attachment picker flow
* saved messages screen
* search screen
* settings screen
* about / credits screen
* loading / error / empty states

---

## Main Chat Screen Priorities

The conversation screen is the most important part of the app and must feel premium and production-ready.

It should include:

* sticky chat header
* avatar and name
* online status
* grouped message bubbles
* timestamps
* read indicators
* typing indicator
* reply preview
* reactions
* composer input
* attachment action
* send button
* jump-to-latest button
* date separators
* unread divider
* attachment cards with expiry badges

---

## Security and Access Philosophy

StooPeed should be positioned and presented as a **restricted private system**.

Suggested tone:

* not public
* access is selective
* use is a privilege, not a right
* access may be revoked at any time

The app should also present terms or warnings that make clear:

* the user is responsible for their own conduct
* malicious or illegal use is the user’s responsibility alone
* the owner/operator is not liable for misuse by users

---

## Product Principles

### 1. Minimal but powerful

Do not overload v1 with unnecessary features.

### 2. Original quality is non-negotiable

Media and files must preserve original quality.

### 3. Temporary media is part of the identity

The 5-day expiry rule is a core product behavior, not an afterthought.

### 4. Messaging experience comes first

The app should feel smooth, fast, and comfortable for daily conversation.

### 5. Private-use focus

This is a private messenger for selected users, not a public social app.

### 6. Design must feel intentional

Cyberpunk minimal should enhance identity without reducing usability.

---

## Suggested V1 Scope

### Must-have in V1

* authentication
* profile basics
* username-based user search
* one-to-one chat
* text messaging
* image/video/file sending
* original-quality attachments
* 5-day attachment expiry
* chat list
* read receipts
* typing indicator
* online presence
* reply to message
* reactions
* edit/delete own message
* saved messages
* pinned chats
* search
* settings
* about / credits

### Nice-to-have after V1

* forward message
* session management
* chat folders
* link previews
* manual early file revoke
* better offline sync
* group chats
* voice notes
* message pinning inside conversation

---

## Long-Term Direction

Future versions may expand into:

* group chats
* channels
* voice messages
* video calls
* advanced privacy tools
* richer local caching
* desktop-first adaptations
* per-file-type retention rules
* stronger sync across devices

These should not distract from getting the core private messaging experience right first.

---

## Success Criteria

StooPeed is successful if it achieves the following:

* feels fast and polished
* looks premium and distinctive
* supports reliable real-time conversation
* transfers files in original quality
* automatically removes attachments after 5 days
* presents a strong private-use identity
* feels usable enough for real daily communication
* remains maintainable and extensible as the project grows

---

## Final Summary

**StooPeed** is a private, cyberpunk minimal messaging app built with **Flutter + Supabase**.

Its defining features are:

* real-time private messaging
* original-quality file sharing
* 5-day auto-expiring attachments
* polished futuristic UI
* selective-access private platform identity

The project should be built with a strong focus on usability, clarity, maintainability, and product cohesion.
