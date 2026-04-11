import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/widgets/app_update_dialog.dart';
import '../../application/app_update_provider.dart';

bool _didScheduleUpdateCheck = false;

/// Hook to check for app updates and show dialog if available
void useAppUpdateChecker(BuildContext context, WidgetRef ref) {
  if (_didScheduleUpdateCheck) return;
  _didScheduleUpdateCheck = true;

  // Check for updates when the app starts or resumes
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      final service = ref.read(appUpdateServiceProvider);
      debugPrint('[UPDATE] Checking for app updates...');

      final update = await service.checkForUpdate();

      if (update != null) {
        debugPrint('[UPDATE] Update available: ${update.version}');
        if (context.mounted) {
          showDialog(
            context: context,
            barrierDismissible: !update.isMandatory,
            builder: (context) => AppUpdateDialog(
              update: update,
              onDismiss: () {
                // User skipped the update
                service.logUpdateStatus(update.version, 'skipped');
              },
            ),
          );
        }
      } else {
        debugPrint('[UPDATE] No updates available');
      }
    } catch (e, stackTrace) {
      debugPrint('[UPDATE] Error checking for updates: $e');
      debugPrintStack(stackTrace: stackTrace);
    }
  });
}
