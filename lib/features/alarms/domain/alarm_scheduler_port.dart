import 'alarm.dart';

/// Port to schedule and cancel alarms with the native platform alarm engine.
abstract class AlarmSchedulerPort {
  Future<void> scheduleAlarm(Alarm alarm, DateTime triggerAt);
  Future<void> cancelAlarm(int alarmId);
}

/// No-op implementation used in tests or before native engine wiring.
class NoopAlarmSchedulerPort implements AlarmSchedulerPort {
  const NoopAlarmSchedulerPort();

  @override
  Future<void> scheduleAlarm(Alarm alarm, DateTime triggerAt) async {}

  @override
  Future<void> cancelAlarm(int alarmId) async {}
}
