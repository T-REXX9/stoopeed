import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/app_update_provider.dart';
import '../../core/services/app_update_service.dart';
import '../../theme/stoopeed_theme.dart';

class AppUpdateDialog extends ConsumerStatefulWidget {
  final AppUpdate update;
  final VoidCallback? onDismiss;

  const AppUpdateDialog({
    super.key,
    required this.update,
    this.onDismiss,
  });

  @override
  ConsumerState<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends ConsumerState<AppUpdateDialog> {
  bool _isDownloading = false;
  double _progress = 0.0;

  Future<void> _handleDownloadAndInstall() async {
    setState(() => _isDownloading = true);

    try {
      final service = ref.read(appUpdateServiceProvider);

      // Download the update
      await service.downloadUpdate(
        widget.update,
        onProgress: (progress) {
          setState(() => _progress = progress);
        },
      );

      // Log success
      await service.logUpdateStatus('', 'downloaded');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Update downloaded. Please restart the app.'),
            duration: Duration(seconds: 5),
          ),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to download update: $e'),
            backgroundColor: StoopeedColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: StoopeedColors.surfaceHigh,
      title: Text(
        'Update Available',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: StoopeedColors.primary,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Version ${widget.update.version}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              widget.update.description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: StoopeedColors.muted,
              ),
            ),
            if (widget.update.changelog != null) ...[
              const SizedBox(height: 16),
              Text(
                'What\'s New:',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              Text(
                widget.update.changelog!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: StoopeedColors.muted,
                ),
              ),
            ],
            if (_isDownloading) ...[
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: _progress,
                backgroundColor: StoopeedColors.surfaceHighest,
                valueColor: AlwaysStoppedAnimation<Color>(
                  StoopeedColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${(_progress * 100).toStringAsFixed(0)}%',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (!widget.update.isMandatory && !_isDownloading)
          TextButton(
            onPressed: () {
              widget.onDismiss?.call();
              Navigator.of(context).pop();
            },
            child: const Text('Skip'),
          ),
        FilledButton(
          onPressed: _isDownloading ? null : _handleDownloadAndInstall,
          child: Text(_isDownloading ? 'Downloading...' : 'Update Now'),
        ),
      ],
    );
  }
}
