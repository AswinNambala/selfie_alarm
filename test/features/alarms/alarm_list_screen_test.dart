import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:selfie_alarm/core/theme/app_theme.dart';
import 'package:selfie_alarm/features/alarms/domain/alarm.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_edit_screen.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_list_screen.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_providers.dart';
import 'package:selfie_alarm/features/settings/presentation/settings_providers.dart';

import '../settings/settings_view_model_test.dart';
import 'fake_alarm_repository.dart';

void main() {
  group('AlarmListScreen', () {
    testWidgets('shows empty state when there are no alarms', (tester) async {
      final repo = FakeAlarmRepository();
      final scheduler = FakeAlarmSchedulerPort();
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmRepositoryProvider.overrideWithValue(repo),
            alarmSchedulerPortProvider.overrideWithValue(scheduler),
            settingsRepositoryProvider
                .overrideWithValue(FakeSettingsRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const AlarmListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No alarms yet'), findsOneWidget);
      expect(find.text('Add your first alarm'), findsOneWidget);
    });

    testWidgets('renders alarm cards and toggles enabled switch', (tester) async {
      final repo = FakeAlarmRepository([
        const Alarm(
          id: 1,
          hour: 6,
          minute: 30,
          label: 'Morning Run',
          repeatDays: {1, 2, 3, 4, 5},
        ),
      ]);
      final scheduler = FakeAlarmSchedulerPort();
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmRepositoryProvider.overrideWithValue(repo),
            alarmSchedulerPortProvider.overrideWithValue(scheduler),
            settingsRepositoryProvider
                .overrideWithValue(FakeSettingsRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const AlarmListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('06:30 AM'), findsOneWidget);
      expect(find.text('Morning Run'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(scheduler.cancelledIds, contains(1));
      final updated = await repo.getAlarmById(1);
      expect(updated?.isEnabled, isFalse);
    });

    testWidgets('AlarmEditScreen renders repeat days without overflow on 360dp width',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = FakeAlarmRepository();
      final scheduler = FakeAlarmSchedulerPort();
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmRepositoryProvider.overrideWithValue(repo),
            alarmSchedulerPortProvider.overrideWithValue(scheduler),
            settingsRepositoryProvider
                .overrideWithValue(FakeSettingsRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const AlarmEditScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Repeat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('swiping an alarm card deletes it and cancels schedule',
        (tester) async {
      final repo = FakeAlarmRepository([
        const Alarm(id: 3, hour: 7, minute: 15, label: 'Delete Me'),
      ]);
      final scheduler = FakeAlarmSchedulerPort();
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            alarmRepositoryProvider.overrideWithValue(repo),
            alarmSchedulerPortProvider.overrideWithValue(scheduler),
            settingsRepositoryProvider
                .overrideWithValue(FakeSettingsRepository()),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const AlarmListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('07:15 AM'), findsOneWidget);

      await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(scheduler.cancelledIds, contains(3));
      expect(await repo.getAlarmById(3), isNull);
      expect(find.text('No alarms yet'), findsOneWidget);
    });
  });
}
