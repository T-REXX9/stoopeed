# App Update System - Quick Reference Card

## 🚀 First Time Setup

```bash
flutter pub get
supabase migration up
supabase functions deploy check_app_updates
```

## 📱 Push an Update

```bash
# 1. Build
flutter build apk --release

# 2. Upload to Storage (via dashboard)

# 3. Insert in SQL console:
insert into public.app_updates (
  version, build_number, platform, 
  release_type, description, 
  download_url, file_size_bytes
) values (
  '1.0.1', 2, 'android', 'patch',
  'Bug fixes', 'https://...', 45000000
);
```

## 🎮 User Experience Flow

```
App starts
    ↓
Check for updates (automatic)
    ↓
Update available? → Show dialog
    ↓ YES
User clicks "Update Now"
    ↓
Download APK (show progress)
    ↓
"Restart app to apply"
    ↓
App restarts → New version
```

## 🔧 Admin Commands

### Make Update Mandatory
```sql
update public.app_updates
set is_mandatory = true
where version = '1.1.0';
```

### Start Gradual Rollout
```sql
update public.app_updates
set rollout_percentage = 25  -- 25% of users
where version = '1.0.1';
```

### Check Adoption Status
```sql
select version, status, count(*) as count
from public.app_update_logs aul
join public.app_updates au on aul.update_id = au.id
group by version, status
order by version desc;
```

### Cancel Update
```sql
update public.app_updates
set is_active = false
where version = '1.0.0';
```

## 📊 Monitor Updates

### View All Active Updates
```sql
select version, platform, rollout_percentage, 
       created_at
from public.app_updates
where is_active = true
order by created_at desc;
```

### Find Users Who Skipped
```sql
select p.username, au.version
from public.app_update_logs aul
join public.profiles p on aul.user_id = p.id
join public.app_updates au on aul.update_id = au.id
where aul.status = 'skipped';
```

### Get Failed Downloads
```sql
select p.username, au.version, aul.error_message
from public.app_update_logs aul
join public.profiles p on aul.user_id = p.id
join public.app_updates au on aul.update_id = au.id
where aul.status = 'failed';
```

## 📁 File Locations

**Backend:**
- `supabase/migrations/202604110003_app_updates.sql`
- `supabase/functions/check_app_updates/index.ts`

**Frontend:**
- `lib/core/services/app_update_service.dart`
- `lib/application/app_update_provider.dart`
- `lib/shared/widgets/app_update_dialog.dart`
- `lib/core/hooks/use_app_update_checker.dart`
- `lib/app.dart` (updated)
- `pubspec.yaml` (updated)

## 📚 Documentation

| File | What It's For |
|------|---------------|
| `SETUP_GUIDE_TLDR.md` | ⭐ START HERE |
| `UPDATE_SYSTEM_SETUP.md` | Detailed setup |
| `APP_UPDATE_GUIDE.md` | Admin guide |
| `UPDATE_EXAMPLES.sql` | SQL examples |
| `DEPLOYMENT_CHECKLIST.md` | Checklist |
| `OTA_UPDATE_SUMMARY.md` | Overview |
| `OTA_SYSTEM_COMPLETE.md` | Full summary |

## 🧪 Test Locally

```bash
# Create test update
flutter build apk --release

# Upload to Supabase Storage
# Get URL, insert into app_updates

# Run app
flutter run

# Should see update dialog on startup
```

## ⚠️ Troubleshooting

**No updates showing?**
- Check `is_active = true`
- Verify platform matches (android/ios)
- Check rollout_percentage

**Download fails?**
- Verify download_url is accessible
- Check file exists and is readable

**Function not found?**
- Run: `supabase functions deploy check_app_updates`
- Check: `supabase functions list`

## 🆘 Emergency - Rollback

If an update breaks things:

```sql
update public.app_updates
set is_active = false
where version = '1.0.1';
```

Users stop getting notified immediately.

## 💡 Pro Tips

1. **Test first** - Always test on emulator/device
2. **Gradual rollout** - Start with 10%, increase slowly
3. **Announce changes** - Tell users what's new
4. **Monitor adoption** - Check app_update_logs daily
5. **Keep old versions** - Old users might still need them

## 🔐 Security Notes

- RLS policies prevent unauthorized access
- Only admins can create updates
- Users can only see their own logs
- Supabase handles encryption

---

**Need more info?** → See `SETUP_GUIDE_TLDR.md`

**Ready to deploy?** → See `DEPLOYMENT_CHECKLIST.md`
