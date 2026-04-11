import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../application/app_controller.dart';
import '../../../core/config/app_environment.dart';
import '../../../domain/models.dart';
import '../../../shared/widgets/stoopeed_ui.dart';
import '../../../theme/stoopeed_theme.dart';

enum AuthScreenMode { signIn, signUp, forgot }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, required this.initialMode});

  final AuthScreenMode initialMode;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _usernameController = TextEditingController();
  late AuthScreenMode _mode;
  bool _submitting = false;
  bool _resetRequested = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final controller = ref.read(appControllerProvider.notifier);
    setState(() => _submitting = true);

    try {
      if (_mode == AuthScreenMode.forgot) {
        await controller.requestPasswordReset(_emailController.text.trim());
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _resetRequested = true;
        });
        return;
      }

      await controller.signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
        username: _usernameController.text.trim(),
        isRegistration: _mode == AuthScreenMode.signUp,
      );

      if (!mounted) return;
      setState(() => _submitting = false);

      final appState = ref.read(appControllerProvider);
      if (appState.isAuthenticated) {
        context.go(appState.canUseMessenger ? '/chats' : '/access-review');
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sign-up request sent. If email confirmation is enabled, approve it before signing in.',
          ),
        ),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);

    return StoopeedScaffold(
      currentTab: AppTab.chats,
      showBottomNavigation: false,
      appBar: ObsidianAppBar(
        title: 'STOOPEED',
        subtitle: state.supabaseConfigured
            ? 'Secure session bootstrap'
            : 'Demo auth fallback',
        leading: IconButton(
          onPressed: () => context.go('/welcome'),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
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
                  Text(
                    'Initialize Session',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Enter credentials to access the secure terminal. ${AppEnvironment.credits}.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: StoopeedColors.muted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _ModeChip(
                        label: 'Sign In',
                        selected: _mode == AuthScreenMode.signIn,
                        onTap: () => setState(() {
                          _mode = AuthScreenMode.signIn;
                          _resetRequested = false;
                        }),
                      ),
                      _ModeChip(
                        label: 'Sign Up',
                        selected: _mode == AuthScreenMode.signUp,
                        onTap: () => setState(() {
                          _mode = AuthScreenMode.signUp;
                          _resetRequested = false;
                        }),
                      ),
                      _ModeChip(
                        label: 'Forgot',
                        selected: _mode == AuthScreenMode.forgot,
                        onTap: () => setState(() {
                          _mode = AuthScreenMode.forgot;
                          _resetRequested = false;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (_resetRequested) ...[
                    ObsidianPanel(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Reset Link Sent',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            state.supabaseConfigured
                                ? 'A password reset link was sent to ${_emailController.text.trim()}. Continue back to sign in after resetting your password.'
                                : 'Demo reset request queued. Return to sign in to continue the flow.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: () => context.go('/sign-in'),
                            child: const Text('Back To Sign In'),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                  if (_mode == AuthScreenMode.signUp) ...[
                    TextField(
                      controller: _usernameController,
                      decoration: const InputDecoration(labelText: 'Username'),
                    ),
                    const SizedBox(height: 18),
                  ],
                  TextField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: 'Identification (Email)',
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (_mode != AuthScreenMode.forgot)
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Access Key (Password)',
                      ),
                    ),
                  const SizedBox(height: 24),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: StoopeedColors.primary,
                      foregroundColor: const Color(0xFF002022),
                      minimumSize: const Size.fromHeight(56),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: _submitting ? null : _submit,
                    child: Text(
                      _submitting
                          ? 'AUTHENTICATING...'
                          : _mode == AuthScreenMode.forgot
                          ? 'Queue Reset'
                          : _mode == AuthScreenMode.signUp
                          ? 'Request Node Access'
                          : 'Authenticate',
                    ),
                  ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    state.hasAcceptedTerms
                        ? 'Terms acknowledged. Proceeding through the restricted access flow.'
                        : 'Terms must be acknowledged before authentication.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: state.hasAcceptedTerms
                          ? StoopeedColors.muted
                          : StoopeedColors.warning,
                    ),
                  ),
                  if (!state.hasAcceptedTerms) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => context.go('/terms'),
                      child: const Text('Review Terms'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            ObsidianPanel(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  const Icon(
                    Icons.bolt_rounded,
                    color: StoopeedColors.secondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      state.supabaseConfigured
                          ? 'Connected to the live StooPeed Supabase project. Authentication now uses real Supabase Auth.'
                          : 'No `SUPABASE_URL` / `SUPABASE_ANON_KEY` provided, so the app is running in polished demo mode.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: StoopeedColors.muted,
                      ),
                    ),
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

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? StoopeedColors.primary.withValues(alpha: 0.14)
              : StoopeedColors.surfaceHigh,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? StoopeedColors.primary.withValues(alpha: 0.24)
                : Colors.white.withValues(alpha: 0.06),
          ),
        ),
        child: Text(
          label.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: selected ? StoopeedColors.primary : StoopeedColors.muted,
          ),
        ),
      ),
    );
  }
}
