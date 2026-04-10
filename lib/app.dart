import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'routing/app_router.dart';
import 'theme/stoopeed_theme.dart';

class StoopeedApp extends ConsumerWidget {
  const StoopeedApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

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
