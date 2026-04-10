import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../application/app_controller.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/stoopeed_ui.dart';
import '../../../theme/stoopeed_theme.dart';

class AccessReviewScreen extends ConsumerStatefulWidget {
  const AccessReviewScreen({super.key});

  @override
  ConsumerState<AccessReviewScreen> createState() => _AccessReviewScreenState();
}

class _AccessReviewScreenState extends ConsumerState<AccessReviewScreen> {
  bool _refreshing = false;

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    try {
      await ref.read(appControllerProvider.notifier).refreshCurrentSession();
    } finally {
      if (mounted) {
        setState(() => _refreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final profile = state.currentProfile;
    final isPending = state.moderationStatus == ModerationStatus.pending;

    return StoopeedScaffold(
      currentTab: AppTab.profile,
      showBottomNavigation: false,
      appBar: ObsidianAppBar(
        title: 'STOOPEED',
        subtitle: isPending ? 'Approval queue' : 'Access restricted',
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          children: [
            ObsidianPanel(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(
                    label: isPending ? 'Awaiting approval' : 'Account banned',
                    color: isPending
                        ? StoopeedColors.tertiary
                        : StoopeedColors.danger,
                    filled: true,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    isPending ? 'ACCESS_PENDING' : 'ACCESS_DENIED',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 44,
                      height: 0.94,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isPending
                        ? 'Your account is signed in as ${profile.handle}, but an administrator still needs to approve it before the encrypted workspace unlocks.'
                        : 'This account has been banned by an administrator. Messenger routes stay locked until an admin restores access.',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: StoopeedColors.muted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: StoopeedColors.primary,
                            foregroundColor: const Color(0xFF002022),
                            minimumSize: const Size.fromHeight(54),
                          ),
                          onPressed: _refreshing ? null : _refresh,
                          child: Text(
                            _refreshing
                                ? 'Checking...'
                                : 'Check Approval Again',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: StoopeedColors.danger,
                      minimumSize: const Size.fromHeight(54),
                      side: BorderSide(
                        color: StoopeedColors.danger.withValues(alpha: 0.25),
                      ),
                    ),
                    onPressed: () async {
                      await ref.read(appControllerProvider.notifier).signOut();
                      if (!context.mounted) return;
                      context.go('/welcome');
                    },
                    child: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const ObsidianPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EyebrowLabel('Review Path'),
                  SizedBox(height: 10),
                  Text(
                    'Admins can approve or ban users from the Admin Protocol screen. Once approved, refresh this screen and the normal messenger routes will reopen automatically.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
