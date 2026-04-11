# App Update System Setup Instructions

## Quick Start

### Step 1: Install Dependencies

```bash
flutter pub get
```

This installs the new packages:
- `package_info_plus`: Get current app version info
- `dio`: Download update files

### Step 2: Deploy Migration

```bash
supabase migration up
```

This creates:
- `public.app_updates` table
- `public.app_update_logs` table
- RLS policies for both tables

### Step 3: Deploy Edge Function

```bash
supabase functions deploy check_app_updates
```

This creates the update checking endpoint.

### Step 4: Verify Integration

The app will automatically:
- Check for updates on startup
- Show dialog if update is available
- Download and log status

## How It Works

### For End Users

1. App starts → Checks Supabase for available updates
2. If update exists → Shows dialog with:
   - Version number
   - Description of changes
   - Changelog (if provided)
   - Download button
3. User clicks "Update Now" → File downloads with progress bar
4. After download → Notification to restart app
5. Next app launch → Uses updated version

### For Admins

1. Generate APK/IPA with new version
2. Upload to Supabase Storage
3. Insert record in `app_updates` table with:
   - Download URL
   - Version number
   - Release notes
   - Platform (android/ios)
   - Rollout percentage
4. All matching users receive the update

## File Structure

```
lib/
├── application/
│   └── app_update_provider.dart       # Riverpod providers
├── core/
│   ├── hooks/
│   │   └── use_app_update_checker.dart # Update check hook
│   └── services/
│       └── app_update_service.dart     # Core update logic
└── shared/
    └── widgets/
        └── app_update_dialog.dart      # Update UI dialog

supabase/
├── migrations/
│   └── 202604110003_app_updates.sql   # DB schema
└── functions/
    └── check_app_updates/
        └── index.ts                     # Update endpoint
```

## Key Components

### AppUpdateService
- Checks for updates via Supabase function
- Downloads files with progress tracking
- Logs update status to backend

### AppUpdateDialog
- Shows update information
- Displays download progress
- Handles user actions (Update/Skip)

### Update Providers
- Manages update state
- Tracks download progress
- Provides access to AppUpdateService

## Testing

### Test Update Checking

```dart
final service = AppUpdateService();
final update = await service.checkForUpdate();
print(update); // null if no update, or AppUpdate object
```

### Test with Local Supabase

```bash
supabase start
# Insert test data into app_updates
supabase functions serve
```

## Troubleshooting

### "No updates available"
- Check that update record is created and `is_active = true`
- Verify platform matches (android/ios)
- Check rollout_percentage value

### Download fails
- Verify download_url is accessible
- Check file exists and is readable
- Ensure file_size_bytes is accurate

### Function not found
- Run `supabase functions deploy check_app_updates`
- Check function is listed: `supabase functions list`

## Database Queries

### View all active updates
```sql
select * from public.app_updates 
where is_active = true 
order by created_at desc;
```

### Check update adoption
```sql
select 
  update_id,
  status,
  count(*) as user_count
from public.app_update_logs
group by update_id, status;
```

### Mark update as inactive
```sql
update public.app_updates 
set is_active = false 
where version = '1.0.0';
```
