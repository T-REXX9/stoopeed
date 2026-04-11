import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dio/dio.dart';

class AppUpdate {
  final String version;
  final int buildNumber;
  final String releaseType;
  final String description;
  final String? changelog;
  final String downloadUrl;
  final int fileSizeBytes;
  final String? fileHash;
  final bool isMandatory;

  AppUpdate({
    required this.version,
    required this.buildNumber,
    required this.releaseType,
    required this.description,
    this.changelog,
    required this.downloadUrl,
    required this.fileSizeBytes,
    this.fileHash,
    required this.isMandatory,
  });

  factory AppUpdate.fromJson(Map<String, dynamic> json) {
    return AppUpdate(
      version: json['version'] as String,
      buildNumber: json['build_number'] as int,
      releaseType: json['release_type'] as String,
      description: json['description'] as String,
      changelog: json['changelog'] as String?,
      downloadUrl: json['download_url'] as String,
      fileSizeBytes: json['file_size_bytes'] as int,
      fileHash: json['file_hash'] as String?,
      isMandatory: json['is_mandatory'] as bool? ?? false,
    );
  }
}

class AppUpdateService {
  static final AppUpdateService _instance = AppUpdateService._internal();

  factory AppUpdateService() {
    return _instance;
  }

  AppUpdateService._internal();

  final _dio = Dio();
  Future<AppUpdate?>? _pendingCheck;
  bool _hasCheckedThisLaunch = false;
  AppUpdate? _lastKnownUpdate;

  /// Check if an update is available for the current app
  Future<AppUpdate?> checkForUpdate() async {
    if (_pendingCheck != null) {
      return _pendingCheck!;
    }

    if (_hasCheckedThisLaunch) {
      return _lastKnownUpdate;
    }

    final future = _performCheck();
    _pendingCheck = future;
    try {
      final update = await future;
      _lastKnownUpdate = update;
      _hasCheckedThisLaunch = true;
      return update;
    } finally {
      _pendingCheck = null;
    }
  }

  Future<AppUpdate?> _performCheck() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final platform = Platform.isAndroid ? 'android' : 'ios';
      final buildNumber = int.tryParse(packageInfo.buildNumber) ?? 0;

      debugPrint('[UPDATE] Current version: ${packageInfo.version}, build: $buildNumber');

      final supabase = Supabase.instance.client;

      try {
        final response = await supabase.functions.invoke(
          'check_app_updates',
          body: {
            'current_version': packageInfo.version,
            'current_build_number': buildNumber,
            'platform': platform,
          },
        ).timeout(
          const Duration(seconds: 10),
          onTimeout: () => throw TimeoutException('Update check timed out'),
        );

        final rawData = response.data;
        if (rawData is! Map) {
          debugPrint('[UPDATE] Unexpected response payload: $rawData');
          return null;
        }

        final data = Map<String, dynamic>.from(rawData);
        debugPrint('[UPDATE] Response: $data');

        if (data['update_available'] != true) {
          final msg = data['message'] ?? 'No updates available';
          debugPrint('[UPDATE] No update available: $msg');
          return null;
        }

        debugPrint('[UPDATE] Update found: ${data['version']}');
        return AppUpdate.fromJson(data);
      } on FunctionException catch (e) {
        debugPrint('[UPDATE] Function error: ${e.status} - ${e.reasonPhrase}');
        if (e.status == 401) {
          debugPrint(
            '[UPDATE] 401 error - check_app_updates is rejecting unauthenticated requests.',
          );
        }
        return null;
      }
    } catch (e, stackTrace) {
      debugPrint('[UPDATE] Error checking for updates: $e');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  /// Download the update file and return the file path
  Future<String> downloadUpdate(
    AppUpdate update, {
    required ValueChanged<double> onProgress,
  }) async {
    try {
      final response = await _dio.download(
        update.downloadUrl,
        _getUpdateFilePath(),
        onReceiveProgress: (count, total) {
          final progress = count / total;
          onProgress(progress);
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to download update: ${response.statusCode}');
      }

      return _getUpdateFilePath();
    } catch (e, stackTrace) {
      debugPrint('Error downloading update: $e');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Log update status to Supabase
  Future<void> logUpdateStatus(
    String updateId,
    String status, {
    String? errorMessage,
  }) async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) return;

      await supabase.from('app_update_logs').upsert({
        'update_id': updateId,
        'user_id': user.id,
        'status': status,
        'error_message': errorMessage,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e, stackTrace) {
      debugPrint('Error logging update status: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  String _getUpdateFilePath() {
    final dir = Directory.systemTemp;
    return '${dir.path}/stoopeed_update.apk';
  }
}
