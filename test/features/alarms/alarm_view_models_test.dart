import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/features/alarms/domain/alarm.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_providers.dart';

import 'fake_alarm_repository.dart';

void main() {
  group('Alarm ViewModels', () {
    late FakeAlarmRepository repo;
    late FakeAlarmSchedulerPort scheduler;
    late ProviderContainer container;

    setUp(() {
      repo = FakeAlarmRepository([
        const Alarm(id: 1, hour: 6, minute: 30, label: 'Gym', repeatDays: {1, 3, 5}),
      ]);
      scheduler = FakeAlarmSchedulerPort();
      container = ProviderContainer(
        overrides: [
          alarmRepositoryProvider.overrideWithValue(repo),
          alarmSchedulerPortProvider.overrideWithValue(scheduler),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await repo.dispose();
    });

    test('AlarmListViewModel loads alarms and toggles schedule', () async {
      final initial = await container.read(alarmListViewModelProvider.future);
      expect(initial.alarms, hasLength(1));
      expect(initial.alarms.first.formattedTime, '06:30');

      await container
          .read(alarmListViewModelProvider.notifier)
          .toggleAlarm(initial.alarms.first, isEnabled: false);

      expect(scheduler.cancelledIds, contains(1));
      final stored = await repo.getAlarmById(1);
      expect(stored?.isEnabled, isFalse);

      await container
          .read(alarmListViewModelProvider.notifier)
          .toggleAlarm(stored!, isEnabled: true);
      expect(scheduler.scheduled.containsKey(1), isTrue);
    });

    test('AlarmEditViewModel saves new alarm and schedules it', () async {
      final vm = container.read(alarmEditViewModelProvider.notifier);
      vm.initForCreate(now: DateTime(2026, 5, 11, 7, 0));
      vm.setTime(hour: 8, minute: 15);
      vm.setLabel('Standup');
      vm.toggleRepeatDay(1);
      vm.toggleRepeatDay(2);

      final saved = await vm.save();
      expect(saved, isNotNull);
      expect(saved!.id, isNotNull);
      expect(saved.formattedTime, '08:15');
      expect(saved.label, 'Standup');
      expect(saved.repeatDays, {1, 2});
      expect(scheduler.scheduled.containsKey(saved.id), isTrue);
    });

    test('AlarmEditViewModel loads and deletes existing alarm', () async {
      final vm = container.read(alarmEditViewModelProvider.notifier);
      await vm.loadAlarm(1);
      expect(container.read(alarmEditViewModelProvider).label, 'Gym');

      final deleted = await vm.delete();
      expect(deleted, isTrue);
      expect(scheduler.cancelledIds, contains(1));
      expect(await repo.getAlarmById(1), isNull);
    });
  });
}
