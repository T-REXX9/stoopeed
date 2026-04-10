import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../application/app_controller.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/stoopeed_ui.dart';
import '../../../theme/stoopeed_theme.dart';

class TermsScreen extends ConsumerWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);

    return StoopeedScaffold(
      currentTab: AppTab.about,
      showBottomNavigation: false,
      appBar: ObsidianAppBar(
        title: 'SECURITY_ENCRYPTION_PROTOCOL',
        subtitle: 'Restricted access terms',
        leading: IconButton(
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              context.pop();
              return;
            }

            if (!state.isAuthenticated) {
              context.go('/welcome');
              return;
            }

            context.go(state.canUseMessenger ? '/about' : '/access-review');
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
          children: [
            const StatusChip(
              label: 'Identity Verification Required',
              filled: true,
            ),
            const SizedBox(height: 20),
            Text(
              'ACCESS RESTRICTED',
              style: Theme.of(
                context,
              ).textTheme.displayLarge?.copyWith(fontSize: 48),
            ),
            const SizedBox(height: 16),
            const ObsidianPanel(
              child: Text(
                'StooPeed is not a public platform. It exists for selected users only, and access may be terminated at any time.',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: const [
                Expanded(
                  child: ObsidianPanel(
                    child: _TermsBlock(
                      title: 'User Status',
                      body:
                          'Your access is permitted, not guaranteed. Your actions are your own.',
                    ),
                  ),
                ),
                SizedBox(width: 14),
                Expanded(
                  child: ObsidianPanel(
                    child: _TermsBlock(
                      title: 'System Integrity',
                      body:
                          'Any illegal, abusive, malicious, or unauthorized use is solely the responsibility of the user.',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ObsidianPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'By entering, you agree that all risk, liability, and consequences arising from your conduct remain yours alone. Use of StooPeed is a privilege. Never a right.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: StoopeedColors.primary,
                      foregroundColor: const Color(0xFF002022),
                      minimumSize: const Size.fromHeight(56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () {
                      ref.read(appControllerProvider.notifier).acceptTerms();
                      if (!state.isAuthenticated) {
                        context.go('/auth');
                        return;
                      }

                      context.go(
                        state.canUseMessenger ? '/about' : '/access-review',
                      );
                    },
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: const Text('I Acknowledge & Agree'),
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

class _TermsBlock extends StatelessWidget {
  const _TermsBlock({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        EyebrowLabel(title, color: StoopeedColors.primary),
        const SizedBox(height: 12),
        Text(
          body,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: StoopeedColors.muted),
        ),
      ],
    );
  }
}
