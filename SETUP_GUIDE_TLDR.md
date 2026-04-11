# App Update System - Quick Start (TL;DR)

## What You Get

✅ Automatic over-the-air app updates
✅ No app store review needed
✅ Instant distribution to all users
✅ Mandatory or optional updates
✅ Gradual rollout control
✅ Download progress tracking
✅ Update adoption monitoring

## 3-Step Setup

### 1️⃣ Install Dependencies
```bash
flutter pub get
```
Adds `package_info_plus` and `dio` to your app.

### 2️⃣ Deploy Database & Function
```bash
supabase migration up
supabase functions deploy check_app_updates
```
Creates tables and edge function in Supabase.

### 3️⃣ Test It
```bash
flutter run
```
App now checks for updates on startup!

---

## How to Push an Update

1. **Build your app**
   ```bash
   flutter build apk --release
   ```

2. **Upload to Supabase Storage** (via console)

3. **Run this SQL** in Supabase console:
   ```sql
   insert into public.app_updates (
     version, build_number, platform, release_type,
     description, download_url, file_size_bytes
   ) values (
     '1.0.1', 2, 'android', 'patch',
     'Bug fixes and improvements',
     'https://storage-link-to-your-apk',
     45000000
   );
   ```

4. **✨ Done!** Users get update notification automatically

---

## File Structure

```
✅ supabase/migrations/202604110003_app_updates.sql
✅ supabase/functions/check_app_updates/index.ts
✅ lib/core/services/app_update_service.dart
✅ lib/application/app_update_provider.dart
✅ lib/shared/widgets/app_update_dialog.dart
✅ lib/core/hooks/use_app_update_checker.dart
✅ lib/app.dart (updated)
✅ pubspec.yaml (updated)
```

---

## Common Tasks

### Make Update Mandatory
```sql
update public.app_updates
set is_mandatory = true
where version = '1.1.0';
```

### Start Gradual Rollout
```sql
update public.app_updates
set rollout_percentage = 25 -- Start with 25% of users
where version = '1.0.1';
```

### Check Adoption
```sql
select version, status, count(*) 
from public.app_updates au
join public.app_update_logs aul on au.id = aul.update_id
group by version, status;
```

### Cancel Update
```sql
update public.app_updates
set is_active = false
where version = '1.0.1';
```

---

## What Happens Next?

1. **User opens app** → Checks for updates
2. **Update available?** → Shows dialog
3. **User clicks "Update Now"** → Downloads APK
4. **After download** → "Restart app to apply"
5. **App restarts** → New version active!

---

## Need Help?

- **Setup questions?** → See `UPDATE_SYSTEM_SETUP.md`
- **Admin guide?** → See `APP_UPDATE_GUIDE.md`
- **SQL examples?** → See `UPDATE_EXAMPLES.sql`
- **Overview?** → See `OTA_UPDATE_SUMMARY.md`
- **Full checklist?** → See `DEPLOYMENT_CHECKLIST.md`

---

## That's It!

You now have a complete over-the-air update system. Push updates whenever you want! 🚀
