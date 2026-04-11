-- Example SQL queries for managing app updates
-- Run these in Supabase SQL Editor as admin

-- ============================================================================
-- 1. CREATE A NEW UPDATE
-- ============================================================================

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
  rollout_percentage,
  created_by
) values (
  '1.0.1',
  2,
  'android',
  'patch',
  'Security patches and bug fixes for the messaging system',
  '- Fixed chat loading issue on slow networks\n- Improved attachment upload speed\n- Fixed typos in UI',
  'https://your-storage-url/stoopeed-1.0.1.apk',
  45000000, -- ~45 MB
  false,
  100,
  (select id from public.profiles where account_role = 'admin' limit 1)
);

-- ============================================================================
-- 2. CREATE CRITICAL UPDATE (MANDATORY)
-- ============================================================================

insert into public.app_updates (
  version,
  build_number,
  platform,
  release_type,
  description,
  download_url,
  file_size_bytes,
  is_mandatory,
  rollout_percentage,
  created_by
) values (
  '1.1.0',
  3,
  'all', -- affects both Android and iOS
  'critical',
  'Critical security update - attachment encryption',
  'https://your-storage-url/stoopeed-1.1.0.apk',
  48000000,
  true, -- MANDATORY - users cannot skip
  100,
  (select id from public.profiles where account_role = 'admin' limit 1)
);

-- ============================================================================
-- 3. GRADUAL ROLLOUT (Start small, increase over time)
-- ============================================================================

-- Launch to 10% of users
insert into public.app_updates (
  version, build_number, platform, release_type,
  description, download_url, file_size_bytes,
  rollout_percentage, created_by
) values (
  '1.0.2', 4, 'ios', 'patch',
  'iOS-specific UI improvements',
  'https://your-storage-url/stoopeed-1.0.2.ipa',
  52000000,
  10, -- Start with 10%
  (select id from public.profiles where account_role = 'admin' limit 1)
);

-- After monitoring, increase to 50%
update public.app_updates
set rollout_percentage = 50
where version = '1.0.2' and platform = 'ios';

-- Then to 100%
update public.app_updates
set rollout_percentage = 100
where version = '1.0.2' and platform = 'ios';

-- ============================================================================
-- 4. DEACTIVATE AN UPDATE
-- ============================================================================

update public.app_updates
set is_active = false
where version = '1.0.0';

-- ============================================================================
-- 5. VIEW ALL ACTIVE UPDATES
-- ============================================================================

select
  version,
  build_number,
  platform,
  release_type,
  is_mandatory,
  rollout_percentage,
  created_at
from public.app_updates
where is_active = true
order by created_at desc;

-- ============================================================================
-- 6. CHECK UPDATE ADOPTION (How many users got each update)
-- ============================================================================

select
  au.version,
  au.platform,
  aul.status,
  count(aul.user_id) as user_count,
  round(100.0 * count(aul.user_id) / (
    select count(distinct user_id) from public.app_update_logs
    where update_id = au.id
  ), 1) as percentage
from public.app_updates au
left join public.app_update_logs aul on au.id = aul.update_id
where au.is_active = true
group by au.version, au.platform, aul.status
order by au.created_at desc;

-- ============================================================================
-- 7. FIND USERS WHO SKIPPED AN UPDATE
-- ============================================================================

select
  p.username,
  p.display_name,
  au.version,
  aul.updated_at as skipped_at
from public.app_update_logs aul
join public.profiles p on aul.user_id = p.id
join public.app_updates au on aul.update_id = au.id
where aul.status = 'skipped'
  and au.version = '1.0.1'
order by aul.updated_at desc;

-- ============================================================================
-- 8. GET FAILED UPDATE DOWNLOADS
-- ============================================================================

select
  p.username,
  p.display_name,
  au.version,
  aul.error_message,
  aul.updated_at
from public.app_update_logs aul
join public.profiles p on aul.user_id = p.id
join public.app_updates au on aul.update_id = au.id
where aul.status = 'failed'
order by aul.updated_at desc;

-- ============================================================================
-- 9. SET VERSION CONSTRAINTS (Only offer to certain app versions)
-- ============================================================================

update public.app_updates
set
  min_app_version = '0.9.0',
  max_app_version = '1.0.5'
where version = '1.0.1';

-- ============================================================================
-- 10. CLEAR UPDATE LOGS (Archive old data)
-- ============================================================================

-- Delete logs older than 30 days
delete from public.app_update_logs
where created_at < now() - interval '30 days';
