import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:selfie_alarm/core/platform/native_alarm_channel.dart';
import 'package:selfie_alarm/core/theme/app_theme.dart';
import 'package:selfie_alarm/core/utils/photo_cache_cleaner.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_providers.dart';
import 'package:selfie_alarm/features/ringing/presentation/hold_to_confirm_button.dart';
import 'package:selfie_alarm/features/ringing/presentation/ringing_providers.dart';
import 'package:selfie_alarm/features/ringing/presentation/ringing_screen.dart';
import 'package:selfie_alarm/features/settings/presentation/settings_providers.dart';

import '../alarms/fake_alarm_repository.dart';
import '../settings/settings_view_model_test.dart';
import 'ringing_view_model_test.dart';

void main() {
  group('RingingScreen widget states', () {
    testWidgets(
      'initial has no snooze/emergency; 1 failure hides emergency; 2 failures reveals Emergency Off',
      (tester) async {
        final repo = FakeAlarmRepository();
        final bridge = FakeNativeAlarmBridge()
          ..pendingAlarm = PendingRingingAlarm(
            id: 5,
            hour: 6,
            minute: 45,
            label: 'Early Flight',
            repeatDaysBitmask: 0,
            startedAtMillis: DateTime.now().millisecondsSinceEpoch,
          );
        final cache = FakePhotoCacheStore();
        addTearDown(repo.dispose);

        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              alarmRepositoryProvider.overrideWithValue(repo),
              alarmSchedulerPortProvider
                  .overrideWithValue(FakeAlarmSchedulerPort()),
              nativeAlarmBridgeProvider.overrideWithValue(bridge),
              photoCacheStoreProvider.overrideWithValue(cache),
              settingsRepositoryProvider
                  .overrideWithValue(FakeSettingsRepository()),
            ],
            child: Builder(
              builder: (context) {
                container = ProviderScope.containerOf(context);
                return MaterialApp(
                  theme: AppTheme.dark(),
                  home: const RingingScreen(),
                );
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Initial state: clock, label, Take selfie button; no snooze, no Emergency Off.
        expect(find.text('06:45'), findsOneWidget);
        expect(find.text('Early Flight'), findsOneWidget);
        expect(find.text('Take selfie'), findsOneWidget);
        expect(find.textContaining('Snooze'), findsNothing);
        expect(find.byType(HoldToConfirmButton), findsNothing);

        // After 1 failure: failure pill appears, still no Emergency Off.
        container
            .read(ringingViewModelProvider.notifier)
            .recordFailedAttempt('Eyes closed');
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('1 failed attempt'), findsOneWidget);
        expect(find.byType(HoldToConfirmButton), findsNothing);

        // After 2 failures: Emergency Off hold-to-confirm button appears.
        container
            .read(ringingViewModelProvider.notifier)
            .recordFailedAttempt('Timeout');
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('2 failed attempts'), findsOneWidget);
        expect(find.byType(HoldToConfirmButton), findsOneWidget);
        expect(find.text('Emergency Off'), findsOneWidget);
        expect(find.text('Hold 2 seconds'), findsOneWidget);
      },
    );
  });
}
