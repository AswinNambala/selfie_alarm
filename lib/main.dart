import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/photo_cache_cleaner.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Privacy rule: purge any leftover selfie cache files on every app start.
  unawaited(const AppPhotoCacheStore().clearAll());
  runApp(const ProviderScope(child: SelfieAlarmApp()));
}

class SelfieAlarmApp extends ConsumerWidget {
  const SelfieAlarmApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Selfie Alarm',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      routerConfig: router,
    );
  }
}
