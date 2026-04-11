# Over-the-Air (OTA) App Update System

## Overview

StooPeed now has a built-in over-the-air update system powered by Supabase. Admins can push app updates and patches to all client applications without going through app stores.

## Features

- **Automatic Update Checking**: App checks for updates on startup
- **Mandatory Updates**: Force critical updates with mandatory flag
- **Rollout Control**: Gradual rollout via percentage-based distribution
- **Version Constraints**: Support min/max version requirements
- **Platform-Specific**: Different updates for Android/iOS
- **Update Tracking**: Monitor which users have downloaded/installed updates
- **File Integrity**: Optional SHA hash verification

## Architecture

### Database Tables

**app_updates**
- Stores available updates for all platforms
- RLS policies allow public read, admin write only
- Fields: version, build_number, platform, release_type, download_url, is_mandatory, etc.

**app_update_logs**
- Tracks update status per user
- Users can only see their own logs
- Status values: available, downloading, downloaded, installed, failed, skipped

### Backend

**Edge Function**: `check_app_updates`
- Handles update checking requests from clients
- Returns latest available update if applicable
- Respects version constraints and rollout percentage
- POST endpoint at `/functions/v1/check_app_updates`

### Frontend

**AppUpdateService** (`lib/core/services/app_update_service.dart`)
- Checks for updates
- Downloads update files
- Logs status to backend

**Update Dialog** (`lib/shared/widgets/app_update_dialog.dart`)
- Shows available update info
- Handles download with progress indication
- Allows skipping (unless mandatory)

## Usage for Admins

### Adding a New Update

1. Upload the APK/IPA file to Supabase Storage
2. Insert a new record into `public.app_updates`:

```sql
insert into public.app_updates (
  version,
  build_number,
  platform,
  release_type,
  description,
  changelog,
  download_url,
  file_size_bytes,
  is_mandatory,
  rollout_percentage
) values (
  '1.0.1',
  2,
  'android',
  'patch',
  'Bug fixes and performance improvements',
  '- Fixed chat loading issue\n- Improved attachment upload speed',
  'https://storage-url/updates/stoopeed-1.0.1.apk',
  45000000,
  false,
  100
);
```

### Rollout Strategies

**Immediate Rollout** (100% of users)
```sql
update public.app_updates 
set rollout_percentage = 100 
where version = '1.0.1';
```

**Gradual Rollout** (start with 10%, increase over time)
```sql
insert into public.app_updates (..., rollout_percentage) 
values (..., 10);

-- Later, increase to 50%
update public.app_updates 
set rollout_percentage = 50 
where version = '1.0.1';
```

**Critical/Mandatory Update**
```sql
update public.app_updates 
set is_mandatory = true 
where version = '1.1.0';
```

## Client Behavior

1. **Startup**: App automatically checks for updates
2. **Update Available**: Shows dialog with update info
3. **User Action**: 
   - Click "Update Now" → Download and notify user to restart
   - Click "Skip" → Skipped (unless mandatory)
4. **Mandatory**: Cannot skip, full restart required

## Implementation Details

- Check runs in background, doesn't block app launch
- Download happens with progress indication
- File saved to temp directory for manual installation
- Status logged to Supabase for admin tracking

## Next Steps

1. Run the migration: `supabase migration up`
2. Publish the edge function
3. Install Flutter dependencies: `flutter pub get`
4. Test with the app

## Notes

- For production APKs, ensure they're signed with your release keystore
- File hashes can be used for integrity verification
- Consider CDN for large file downloads
- Monitor app_update_logs for adoption metrics
