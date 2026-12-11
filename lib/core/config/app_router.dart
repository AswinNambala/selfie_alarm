import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/alarms/presentation/alarm_edit_screen.dart';
import '../../features/alarms/presentation/alarm_list_screen.dart';
import '../widgets/design_system_gallery_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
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
        path: '/settings',
        builder: (context, state) => const DesignSystemGalleryScreen(),
      ),
    ],
  );
});
