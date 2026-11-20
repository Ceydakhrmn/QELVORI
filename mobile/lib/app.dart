import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'features/guest/presentation/upgrade_sheet.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/theme_mode_controller.dart';

class QelvoriApp extends ConsumerWidget {
  const QelvoriApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'QELVORI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => UpgradePromptHost(child: child ?? const SizedBox.shrink()),
    );
  }
}
