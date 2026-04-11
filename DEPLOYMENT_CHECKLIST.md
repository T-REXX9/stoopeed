# App Update System - Deployment Checklist

Complete these steps to enable over-the-air updates for your app.

## Pre-Deployment

- [ ] Review `OTA_UPDATE_SUMMARY.md` for overview
- [ ] Read `APP_UPDATE_GUIDE.md` for detailed documentation
- [ ] Review `UPDATE_SYSTEM_SETUP.md` for setup steps
- [ ] Check `UPDATE_EXAMPLES.sql` for example queries

## Step 1: Update Dependencies

- [ ] Run `flutter pub get`
- [ ] Verify `package_info_plus` installed
- [ ] Verify `dio` installed
- [ ] Check `pubspec.lock` updated

## Step 2: Deploy Database Schema

- [ ] Create migration file: `202604110003_app_updates.sql`
- [ ] Run migration: `supabase migration up`
- [ ] Verify tables created:
  - [ ] `public.app_updates` exists
  - [ ] `public.app_update_logs` exists
- [ ] Verify RLS policies created
- [ ] Verify indexes created

## Step 3: Deploy Edge Function

- [ ] Create function: `supabase/functions/check_app_updates/index.ts`
- [ ] Deploy function: `supabase functions deploy check_app_updates`
- [ ] Verify function deployed: `supabase functions list`
- [ ] Test function manually with curl or Postman

## Step 4: Integrate Flutter Code

- [ ] Create `lib/core/services/app_update_service.dart`
- [ ] Create `lib/application/app_update_provider.dart`
- [ ] Create `lib/shared/widgets/app_update_dialog.dart`
- [ ] Create `lib/core/hooks/use_app_update_checker.dart`
- [ ] Update `lib/app.dart` with update checker

## Step 5: Build and Test

- [ ] Run `flutter analyze` - no errors
- [ ] Run `flutter test` - all tests pass
- [ ] Build debug APK: `flutter build apk`
- [ ] Build debug IPA: `flutter build ios`
- [ ] Test on Android emulator/device
- [ ] Test on iOS simulator/device

## Step 6: Create Test Update

- [ ] Build release APK: `flutter build apk --release`
- [ ] Upload APK to Supabase Storage
- [ ] Get download URL from Storage
- [ ] Insert test update record (see `UPDATE_EXAMPLES.sql`)
- [ ] Test app receives update notification

## Step 7: Verify Features

- [ ] [ ] Auto-check on app startup works
- [ ] [ ] Dialog displays correctly
- [ ] [ ] Download progress shows
- [ ] [ ] Non-mandatory update can be skipped
- [ ] [ ] Mandatory update cannot be skipped
- [ ] [ ] Update logs recorded in database
- [ ] [ ] Rollout percentage works correctly

## Step 8: Production Deployment

- [ ] Review and sign release APK/IPA
- [ ] Upload to Supabase Storage
- [ ] Insert production update record
- [ ] Set rollout_percentage to test value (10-25%)
- [ ] Monitor app_update_logs for issues
- [ ] Increase rollout_percentage gradually
- [ ] Set to 100% once confident

## Step 9: Documentation

- [ ] Update app README with update info
- [ ] Add update system to feature list
- [ ] Brief team on admin procedures
- [ ] Share `APP_UPDATE_GUIDE.md` with admins
- [ ] Set up monitoring/alerts for failed downloads

## Post-Deployment

- [ ] Monitor update adoption rates
- [ ] Check for download errors
- [ ] Respond to user feedback
- [ ] Plan next update cycle
- [ ] Archive old update logs as needed

## Rollback Plan

If issues occur:

1. Set `is_active = false` on problematic update
2. Users will stop receiving that update
3. Previous version remains available
4. Deploy fix and create new update record

```sql
update public.app_updates
set is_active = false
where version = '1.0.1';
```

## Support

- For app development issues: See Flutter documentation
- For Supabase issues: See Supabase docs
- For deployment help: Check UPDATE_SYSTEM_SETUP.md
- For admin operations: Check APP_UPDATE_GUIDE.md and UPDATE_EXAMPLES.sql
