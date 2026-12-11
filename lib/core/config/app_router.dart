import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/alarms/presentation/alarm_edit_screen.dart';
import '../../features/alarms/presentation/alarm_list_screen.dart';
import '../../features/challenge/presentation/challenge_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/ringing/presentation/ringing_screen.dart';
import '../../features/ringing/presentation/success_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../widgets/design_system_gallery_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final defaultRoute =
      WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  final initialLocation = defaultRoute == '/ring' ? '/ring' : '/';

  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const AlarmListScreen(),
      ),
      GoRoute(
        path: '/alarm/new',
        builder: (context, state) => const AlarmEditScreen(),
      ),
      GoRoute(
        path: '/alarm/:id/edit',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          return AlarmEditScreen(alarmId: id);
        },
      ),
      GoRoute(
        path: '/ring',
        builder: (context, state) => const RingingScreen(),
      ),
      GoRoute(
        path: '/ring/success',
        builder: (context, state) {
          final isEmergency = state.uri.queryParameters['mode'] == 'emergency';
          return RingSuccessScreen(isEmergency: isEmergency);
        },
      ),
      GoRoute(
        path: '/challenge',
        builder: (context, state) => const ChallengeScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/gallery',
        builder: (context, state) => const DesignSystemGalleryScreen(),
      ),
    ],
  );
});
