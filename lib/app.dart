import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'routing/app_router.dart';
import 'theme/stoopeed_theme.dart';
import 'core/hooks/use_app_update_checker.dart';

class StoopeedApp extends ConsumerWidget {
  const StoopeedApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    // Check for app updates
    useAppUpdateChecker(context, ref);

    return MaterialApp.router(
      title: 'StooPeed',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      theme: StoopeedTheme.dark(),
      darkTheme: StoopeedTheme.dark(),
      routerConfig: router,
    );
  }
}
