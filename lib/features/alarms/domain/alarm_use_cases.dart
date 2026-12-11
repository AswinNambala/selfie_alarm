import 'alarm.dart';
import 'alarm_repository.dart';
import 'alarm_scheduler_port.dart';
import 'next_occurrence_calculator.dart';

/// Saves an alarm to persistence and syncs its schedule with the native engine.
class SaveAlarmUseCase {
  const SaveAlarmUseCase({
    required this.repository,
    required this.scheduler,
  });

  final AlarmRepository repository;
  final AlarmSchedulerPort scheduler;

  Future<Alarm> call(Alarm alarm, {DateTime? now}) async {
    final saved = await repository.saveAlarm(alarm);
    final alarmId = saved.id;
    if (alarmId != null) {
      if (saved.isEnabled) {
        final next = NextOccurrenceCalculator.nextTrigger(saved, now: now);
        await scheduler.scheduleAlarm(saved, next);
      } else {
        await scheduler.cancelAlarm(alarmId);
      }
    }
    return saved;
  }
}

/// Toggles an alarm's enabled state and updates the native schedule.
class ToggleAlarmUseCase {
  const ToggleAlarmUseCase({
    required this.repository,
    required this.scheduler,
  });

  final AlarmRepository repository;
  final AlarmSchedulerPort scheduler;

  Future<void> call(Alarm alarm, {required bool isEnabled, DateTime? now}) async {
    final alarmId = alarm.id;
    if (alarmId == null) return;
    await repository.setAlarmEnabled(alarmId, isEnabled: isEnabled);
    if (isEnabled) {
      final updated = alarm.copyWith(isEnabled: true);
      final next = NextOccurrenceCalculator.nextTrigger(updated, now: now);
      await scheduler.scheduleAlarm(updated, next);
    } else {
      await scheduler.cancelAlarm(alarmId);
    }
  }
}

/// Deletes an alarm from persistence and cancels any scheduled native alarm.
class DeleteAlarmUseCase {
  const DeleteAlarmUseCase({
    required this.repository,
    required this.scheduler,
  });

  final AlarmRepository repository;
  final AlarmSchedulerPort scheduler;

  Future<void> call(int alarmId) async {
    await scheduler.cancelAlarm(alarmId);
    await repository.deleteAlarm(alarmId);
  }
}
