import 'alarm.dart';

/// Repository contract for persisting and observing alarms.
abstract class AlarmRepository {
  Stream<List<Alarm>> watchAlarms();
  Future<List<Alarm>> getAlarms();
  Future<Alarm?> getAlarmById(int id);
  Future<Alarm> saveAlarm(Alarm alarm);
  Future<void> deleteAlarm(int id);
  Future<void> setAlarmEnabled(int id, {required bool isEnabled});
  Future<void> logEmergencyDismiss({
    required int alarmId,
    required DateTime dismissedAt,
    required int failedAttempts,
  });
}
