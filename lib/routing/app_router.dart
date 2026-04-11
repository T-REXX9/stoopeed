import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../application/app_controller.dart';
import '../features/admin/presentation/access_review_screen.dart';
import '../features/admin/presentation/admin_screen.dart';
import '../features/about/presentation/about_screen.dart';
import '../features/auth/presentation/auth_screen.dart';
import '../features/chats/presentation/chat_screens.dart';
import '../features/contacts/presentation/contact_search_screen.dart';
import '../features/legal/presentation/terms_screen.dart';
import '../features/onboarding/presentation/onboarding_screens.dart';
import '../features/saved_messages/presentation/saved_messages_screen.dart';
import '../features/settings/presentation/profile_settings_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
GoRouter? _appRouter;
typedef AppRedirectState = ({
  bool splashComplete,
  bool hasAcceptedTerms,
  bool isAuthenticated,
  bool canUseMessenger,
  bool isAdmin,
});

final appRedirectStateProvider = Provider<AppRedirectState>((ref) {
  final state = ref.watch(appControllerProvider);
  return (
    splashComplete: state.splashComplete,
    hasAcceptedTerms: state.hasAcceptedTerms,
    isAuthenticated: state.isAuthenticated,
    canUseMessenger: state.canUseMessenger,
    isAdmin: state.isAdmin,
  );
});

final appRouterProvider = Provider<GoRouter>((ref) {
  String signedInLanding(AppRedirectState appState) =>
      appState.canUseMessenger ? '/chats' : '/access-review';

  _appRouter ??= GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(path: '/terms', builder: (context, state) => const TermsScreen()),
      GoRoute(
        path: '/auth',
        redirect: (context, state) => '/sign-in',
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) =>
            const AuthScreen(initialMode: AuthScreenMode.signIn),
      ),
      GoRoute(
        path: '/sign-up',
        builder: (context, state) =>
            const AuthScreen(initialMode: AuthScreenMode.signUp),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) =>
            const AuthScreen(initialMode: AuthScreenMode.forgot),
      ),
      GoRoute(
        path: '/access-review',
        builder: (context, state) => const AccessReviewScreen(),
      ),
      GoRoute(
        path: '/chats',
        builder: (context, state) => const ChatListScreen(),
      ),
      GoRoute(
        path: '/chat/:chatId',
        builder: (context, state) =>
            ChatConversationScreen(chatId: state.pathParameters['chatId']!),
      ),
      GoRoute(
        path: '/contacts',
        builder: (context, state) => const ContactSearchScreen(),
      ),
      GoRoute(
        path: '/saved',
        builder: (context, state) => const SavedMessagesScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileSettingsScreen(),
      ),
      GoRoute(path: '/admin', builder: (context, state) => const AdminScreen()),
      GoRoute(path: '/about', builder: (context, state) => const AboutScreen()),
    ],
    redirect: (context, state) {
      final appState = ref.read(appRedirectStateProvider);
      final location = state.uri.path;
      final isPublic =
          location == '/splash' ||
          location == '/welcome' ||
          location == '/terms' ||
          location == '/auth' ||
          location == '/sign-in' ||
          location == '/sign-up' ||
          location == '/forgot-password';
      final isAccessReview = location == '/access-review';
      final requiresAuth = !isPublic;

      if (!appState.splashComplete && location != '/splash') {
        return '/splash';
      }

      if (appState.splashComplete && location == '/splash') {
        return appState.isAuthenticated ? signedInLanding(appState) : '/welcome';
      }

      if (!appState.hasAcceptedTerms &&
          (location == '/auth' ||
              location == '/sign-in' ||
              location == '/sign-up' ||
              location == '/forgot-password')) {
        return '/terms';
      }

      if (!appState.isAuthenticated && requiresAuth) {
        return '/welcome';
      }

      if (appState.isAuthenticated &&
          !appState.canUseMessenger &&
          !isAccessReview) {
        return '/access-review';
      }

      if (appState.canUseMessenger && isAccessReview) {
        return '/chats';
      }

      if (location == '/admin' && !appState.isAdmin) {
        return appState.canUseMessenger ? '/chats' : '/access-review';
      }

      if (appState.isAuthenticated &&
          (location == '/auth' ||
              location == '/sign-in' ||
              location == '/sign-up' ||
              location == '/forgot-password')) {
        return signedInLanding(appState);
      }

      if (appState.isAuthenticated && location == '/welcome') {
        return signedInLanding(appState);
      }

      return null;
    },
  );

  ref.listen<AppRedirectState>(appRedirectStateProvider, (previous, next) {
    _appRouter?.refresh();
  });

  return _appRouter!;
});
