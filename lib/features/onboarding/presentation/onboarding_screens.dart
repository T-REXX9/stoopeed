import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../application/app_controller.dart';
import '../../../core/config/app_environment.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/stoopeed_ui.dart';
import '../../../theme/stoopeed_theme.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1350), () {
      ref.read(appControllerProvider.notifier).completeSplash();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: StoopeedColors.background,
      body: Stack(
        children: [
          const Positioned.fill(
            child: ColoredBox(color: StoopeedColors.background),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'STOOPEED',
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: StoopeedColors.primary,
                    letterSpacing: -2.8,
                  ),
                ),
                const SizedBox(height: 20),
                const StatusChip(
                  label: 'Private. Original. Temporary.',
                  filled: true,
                ),
                const SizedBox(height: 28),
                const SizedBox(
                  width: 200,
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: StoopeedColors.surfaceHigh,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      StoopeedColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  AppEnvironment.credits,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);

    return StoopeedScaffold(
      currentTab: state.isAuthenticated ? AppTab.chats : AppTab.about,
      showBottomNavigation: false,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 40),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'STOOPEED',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: StoopeedColors.primary,
                    letterSpacing: 1.4,
                  ),
                ),
                StatusChip(
                  label: state.supabaseConfigured
                      ? 'Supabase live'
                      : 'Demo mode',
                  color: state.supabaseConfigured
                      ? StoopeedColors.primary
                      : StoopeedColors.tertiary,
                  filled: true,
                ),
              ],
            ),
            const SizedBox(height: 60),
            const StatusChip(label: 'End-to-End Encrypted', filled: true),
            const SizedBox(height: 18),
            Text(
              'Private.\nOriginal.\nTemporary.',
              style: Theme.of(
                context,
              ).textTheme.displayLarge?.copyWith(fontSize: 56, height: 0.95),
            ),
            const SizedBox(height: 20),
            Text(
              'Experience surgical precision in digital exchange. High-speed encrypted messaging paired with full-fidelity file sharing that self-destructs after 120 hours.',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: StoopeedColors.muted),
            ),
            const SizedBox(height: 30),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: StoopeedColors.primary,
                      foregroundColor: const Color(0xFF002022),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () {
                      context.go(state.hasAcceptedTerms ? '/sign-in' : '/terms');
                    },
                    child: const Text('Sign In'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: StoopeedColors.primary,
                      side: BorderSide(
                        color: StoopeedColors.outlineVariant.withValues(alpha: 0.45),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () =>
                        context.go(state.hasAcceptedTerms ? '/sign-up' : '/terms'),
                    child: const Text('Sign Up'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: StoopeedColors.secondary,
                      side: BorderSide(
                        color: StoopeedColors.secondary.withValues(alpha: 0.35),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () => context.go(
                      state.hasAcceptedTerms ? '/forgot-password' : '/terms',
                    ),
                    child: const Text('Forgot Password'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => context.go('/terms'),
              child: Text(
                state.hasAcceptedTerms ? 'Review Terms' : 'Accept Terms First',
              ),
            ),
            const SizedBox(height: 30),
            const _FeatureGrid(),
          ],
        ),
      ),
    );
  }
}

class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        _FeatureCard(
          icon: Icons.photo_camera_back_outlined,
          title: 'Original Quality',
          description:
              'No compression. Your RAW files, 4K videos, and source documents stay intact.',
          color: StoopeedColors.primary,
        ),
        SizedBox(height: 14),
        _FeatureCard(
          icon: Icons.timer_outlined,
          title: '5-Day Lifespan',
          description:
              'Attachments expire after 120 hours and remain in chat as unavailable placeholders.',
          color: StoopeedColors.secondary,
        ),
        SizedBox(height: 14),
        _FeatureCard(
          icon: Icons.security_outlined,
          title: 'Private Core',
          description:
              'Selective-access operator identity with a cyberpunk minimal control surface.',
          color: StoopeedColors.tertiary,
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ObsidianPanel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: StoopeedColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
