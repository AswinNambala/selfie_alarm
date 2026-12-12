import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:selfie_alarm/core/platform/native_alarm_channel.dart';
import 'package:selfie_alarm/core/theme/app_theme.dart';
import 'package:selfie_alarm/core/utils/photo_cache_cleaner.dart';
import 'package:selfie_alarm/features/alarms/domain/alarm.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_edit_screen.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_list_screen.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_providers.dart';
import 'package:selfie_alarm/features/onboarding/presentation/onboarding_screen.dart';
import 'package:selfie_alarm/features/ringing/presentation/ringing_screen.dart';
import 'package:selfie_alarm/features/ringing/presentation/success_screen.dart';
import 'package:selfie_alarm/features/settings/presentation/settings_providers.dart';
import 'package:selfie_alarm/features/settings/presentation/settings_screen.dart';

import '../features/alarms/fake_alarm_repository.dart';
import '../features/ringing/ringing_view_model_test.dart';
import '../features/settings/settings_view_model_test.dart';

void main() {
  const viewports = <({String name, Size size})>[
    (name: 'small phone 320x568', size: Size(320, 568)),
    (name: 'landscape phone 800x360', size: Size(800, 360)),
    (name: 'tablet portrait 800x1280', size: Size(800, 1280)),
    (name: 'tablet landscape 1280x800', size: Size(1280, 800)),
  ];

  Future<void> pumpResponsive(
    WidgetTester tester, {
    required Size size,
    required Widget child,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = FakeAlarmRepository([
      const Alarm(
        id: 1,
        hour: 7,
        minute: 30,
        label: 'Morning Workout',
        repeatDays: {1, 2, 3, 4, 5},
      ),
    ]);
    addTearDown(repo.dispose);

    final bridge = FakeNativeAlarmBridge()
      ..pendingAlarm = PendingRingingAlarm(
        id: 1,
        hour: 7,
        minute: 30,
        label: 'Morning Workout',
        repeatDaysBitmask: 31,
        startedAtMillis: DateTime.now().millisecondsSinceEpoch,
      );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          alarmRepositoryProvider.overrideWithValue(repo),
          alarmSchedulerPortProvider
              .overrideWithValue(FakeAlarmSchedulerPort()),
          nativeAlarmBridgeProvider.overrideWithValue(bridge),
          photoCacheStoreProvider.overrideWithValue(FakePhotoCacheStore()),
          settingsRepositoryProvider
              .overrideWithValue(FakeSettingsRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: child,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);
  }

  group('Responsive layout across phones, landscape, and tablets', () {
    for (final vp in viewports) {
      testWidgets('AlarmListScreen has no overflow on ${vp.name}',
          (tester) async {
        await pumpResponsive(
          tester,
          size: vp.size,
          child: const AlarmListScreen(),
        );
      });

      testWidgets('AlarmEditScreen has no overflow on ${vp.name}',
          (tester) async {
        await pumpResponsive(
          tester,
          size: vp.size,
          child: const AlarmEditScreen(),
        );
      });

      testWidgets('RingingScreen has no overflow on ${vp.name}',
          (tester) async {
        await pumpResponsive(
          tester,
          size: vp.size,
          child: const RingingScreen(),
        );
      });

      testWidgets('RingSuccessScreen has no overflow on ${vp.name}',
          (tester) async {
        await pumpResponsive(
          tester,
          size: vp.size,
          child: const RingSuccessScreen(),
        );
      });

      testWidgets('SettingsScreen has no overflow on ${vp.name}',
          (tester) async {
        await pumpResponsive(
          tester,
          size: vp.size,
          child: const SettingsScreen(),
        );
      });

      testWidgets('OnboardingScreen has no overflow on ${vp.name}',
          (tester) async {
        await pumpResponsive(
          tester,
          size: vp.size,
          child: const OnboardingScreen(),
        );
      });
    }
  });
}
