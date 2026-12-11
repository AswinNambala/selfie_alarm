import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/features/alarms/presentation/alarm_providers.dart';
import 'package:selfie_alarm/main.dart';

import 'features/alarms/fake_alarm_repository.dart';

void main() {
  testWidgets('App shell renders Alarms home screen',
      (WidgetTester tester) async {
    final repo = FakeAlarmRepository();
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          alarmRepositoryProvider.overrideWithValue(repo),
          alarmSchedulerPortProvider
              .overrideWithValue(FakeAlarmSchedulerPort()),
        ],
        child: const SelfieAlarmApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Selfie Alarm'), findsOneWidget);
    expect(find.text('No alarms yet'), findsOneWidget);
  });
}
