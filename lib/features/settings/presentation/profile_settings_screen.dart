import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../application/app_controller.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/stoopeed_ui.dart';
import '../../../theme/stoopeed_theme.dart';

class ProfileSettingsScreen extends ConsumerStatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  ConsumerState<ProfileSettingsScreen> createState() =>
      _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends ConsumerState<ProfileSettingsScreen> {
  bool _presenceVisible = true;
  bool _preserveMetadata = true;
  bool _autoDownload = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final profile = state.currentProfile;

    return StoopeedScaffold(
      currentTab: AppTab.profile,
      appBar: ObsidianAppBar(
        title: 'STOOPEED',
        subtitle: 'Operator profile',
        actions: [
          IconButton(
            onPressed: () => context.go('/about'),
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
          children: [
            ObsidianPanel(
              child: Column(
                children: [
                  OperatorAvatar(
                    label: profile.displayName,
                    presence: profile.presence,
                    size: 96,
                    square: true,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    profile.handle,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: StoopeedColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    profile.tagline,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: StoopeedColors.muted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const StatusChip(
                    label: 'Operator Status: Active',
                    filled: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const EyebrowLabel('Core Systems'),
            const SizedBox(height: 12),
            _SettingsToggleTile(
              icon: Icons.visibility_outlined,
              title: 'Presence visibility',
              subtitle: 'Expose online / offline state to approved contacts.',
              value: _presenceVisible,
              onChanged: (value) => setState(() => _presenceVisible = value),
            ),
            const SizedBox(height: 12),
            _SettingsToggleTile(
              icon: Icons.perm_media_outlined,
              title: 'Preserve original metadata',
              subtitle:
                  'Keep file name, size, and capture details where possible.',
              value: _preserveMetadata,
              onChanged: (value) => setState(() => _preserveMetadata = value),
            ),
            const SizedBox(height: 12),
            _SettingsToggleTile(
              icon: Icons.download_for_offline_outlined,
              title: 'Auto-download on Wi-Fi',
              subtitle: 'Disabled by default to respect storage limits.',
              value: _autoDownload,
              onChanged: (value) => setState(() => _autoDownload = value),
            ),
            const SizedBox(height: 18),
            if (state.isAdmin) ...[
              ObsidianPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const EyebrowLabel(
                      'Administrator',
                      color: StoopeedColors.tertiary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Admin Protocol',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Approve pending operators, review the user roster, and ban accounts from the dedicated moderation console.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: StoopeedColors.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: StoopeedColors.tertiary,
                        foregroundColor: const Color(0xFF25002F),
                      ),
                      onPressed: () => context.go('/admin'),
                      child: const Text('Open Admin Protocol'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
            ObsidianPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Storage',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    profile.storageUsedLabel,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: StoopeedColors.muted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ProgressMeter(
                    progress: profile.storagePercent,
                    color: StoopeedColors.tertiary,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: const [
                      Expanded(
                        child: StatusChip(
                          label: '5-Day Retention',
                          color: StoopeedColors.warning,
                        ),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: StatusChip(
                          label: 'Private Bucket',
                          filled: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ObsidianPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Credits',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Created by MelsonBacuen. System architecture and encrypted protocols maintained by the Obsidian Lens direction.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: StoopeedColors.muted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: () => context.go('/about'),
                    child: const Text('View Full Manifesto'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: StoopeedColors.danger,
                side: BorderSide(
                  color: StoopeedColors.danger.withValues(alpha: 0.25),
                ),
                minimumSize: const Size.fromHeight(56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              onPressed: () async {
                await ref.read(appControllerProvider.notifier).signOut();
                if (!context.mounted) return;
                context.go('/welcome');
              },
              child: const Text('Terminate Session'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsToggleTile extends StatelessWidget {
  const _SettingsToggleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return ObsidianPanel(
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: StoopeedColors.surfaceHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: StoopeedColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title),
                const SizedBox(height: 4),
                Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
