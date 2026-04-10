import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppEnvironment {
  static const appName = 'StooPeed';
  static const credits = 'Created by MelsonBacuen';
  static const attachmentRetentionDays = 5;
  static const _defaultSupabaseUrl = 'https://uiylagdfbizgwonmgnju.supabase.co';
  static const _defaultSupabasePublishableKey =
      'sb_publishable_cmHwYnDccaNCksSk-_b-0A_vRaNq1aC';
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: _defaultSupabaseUrl,
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: _defaultSupabasePublishableKey,
  );
  static const attachmentsBucket = String.fromEnvironment(
    'SUPABASE_ATTACHMENTS_BUCKET',
    defaultValue: 'attachments-private',
  );

  static bool _bootstrapped = false;
  static bool _supabaseEnabled = false;

  static bool get hasSupabaseConfiguration =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static bool get supabaseEnabled => _supabaseEnabled;

  static Future<void> bootstrapSupabase() async {
    if (_bootstrapped) return;
    _bootstrapped = true;

    if (!hasSupabaseConfiguration) {
      _supabaseEnabled = false;
      return;
    }

    try {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
      _supabaseEnabled = true;
    } catch (error, stackTrace) {
      _supabaseEnabled = false;
      debugPrint('Supabase bootstrap failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
