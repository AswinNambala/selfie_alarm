import 'package:drift/drift.dart';

import '../domain/alarm.dart';
import '../domain/alarm_repository.dart';
import 'alarm_database.dart';

/// Drift-backed SQLite implementation of [AlarmRepository].
class DriftAlarmRepository implements AlarmRepository {
  DriftAlarmRepository(this._db);

  final AlarmDatabase _db;

  @override
  Stream<List<Alarm>> watchAlarms() {
    final query = _db.select(_db.alarmsTable)
      ..orderBy([
        (t) => OrderingTerm.asc(t.hour),
        (t) => OrderingTerm.asc(t.minute),
        (t) => OrderingTerm.asc(t.id),
      ]);
    return query.watch().map((rows) => rows.map(_toDomain).toList());
  }

  @override
  Future<List<Alarm>> getAlarms() async {
    final query = _db.select(_db.alarmsTable)
      ..orderBy([
        (t) => OrderingTerm.asc(t.hour),
        (t) => OrderingTerm.asc(t.minute),
        (t) => OrderingTerm.asc(t.id),
      ]);
    final rows = await query.get();
    return rows.map(_toDomain).toList();
  }

  @override
  Future<Alarm?> getAlarmById(int id) async {
    final query = _db.select(_db.alarmsTable)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<Alarm> saveAlarm(Alarm alarm) async {
    final now = DateTime.now();
    if (alarm.id == null) {
      final insertedId = await _db.into(_db.alarmsTable).insert(
            AlarmsTableCompanion.insert(
              hour: alarm.hour,
              minute: alarm.minute,
              label: Value(alarm.label),
              isEnabled: Value(alarm.isEnabled),
              repeatDaysBitmask: Value(alarm.repeatDaysBitmask),
              soundUri: Value(alarm.soundUri),
              vibrate: Value(alarm.vibrate),
              gradualVolume: Value(alarm.gradualVolume),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      return alarm.copyWith(id: insertedId, createdAt: now, updatedAt: now);
    }

    await (_db.update(_db.alarmsTable)..where((t) => t.id.equals(alarm.id!)))
        .write(
      AlarmsTableCompanion(
        hour: Value(alarm.hour),
        minute: Value(alarm.minute),
        label: Value(alarm.label),
        isEnabled: Value(alarm.isEnabled),
        repeatDaysBitmask: Value(alarm.repeatDaysBitmask),
        soundUri: Value(alarm.soundUri),
        vibrate: Value(alarm.vibrate),
        gradualVolume: Value(alarm.gradualVolume),
        updatedAt: Value(now),
      ),
    );
    return alarm.copyWith(updatedAt: now);
  }

  @override
  Future<void> deleteAlarm(int id) async {
    await (_db.delete(_db.alarmsTable)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> setAlarmEnabled(int id, {required bool isEnabled}) async {
    await (_db.update(_db.alarmsTable)..where((t) => t.id.equals(id))).write(
      AlarmsTableCompanion(
        isEnabled: Value(isEnabled),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<void> logEmergencyDismiss({
    required int alarmId,
    required DateTime dismissedAt,
    required int failedAttempts,
  }) async {
    await _db.into(_db.emergencyDismissLogsTable).insert(
          EmergencyDismissLogsTableCompanion.insert(
            alarmId: alarmId,
            dismissedAt: dismissedAt,
            failedAttempts: failedAttempts,
          ),
        );
  }

  Alarm _toDomain(AlarmsTableData row) {
    return Alarm(
      id: row.id,
      hour: row.hour,
      minute: row.minute,
      label: row.label,
      isEnabled: row.isEnabled,
      repeatDays: Alarm.repeatDaysFromBitmask(row.repeatDaysBitmask),
      soundUri: row.soundUri,
      vibrate: row.vibrate,
      gradualVolume: row.gradualVolume,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
