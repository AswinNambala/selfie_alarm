import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'alarm_database.g.dart';

class AlarmsTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get hour => integer()();
  IntColumn get minute => integer()();
  TextColumn get label => text().withDefault(const Constant(''))();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get repeatDaysBitmask => integer().withDefault(const Constant(0))();
  TextColumn get soundUri => text().nullable()();
  BoolColumn get vibrate => boolean().withDefault(const Constant(true))();
  BoolColumn get gradualVolume =>
      boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

class EmergencyDismissLogsTable extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get alarmId => integer()();
  DateTimeColumn get dismissedAt => dateTime()();
  IntColumn get failedAttempts => integer()();
}

@DriftDatabase(tables: [AlarmsTable, EmergencyDismissLogsTable])
class AlarmDatabase extends _$AlarmDatabase {
  AlarmDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'selfie_alarm_db'));

  @override
  int get schemaVersion => 1;
}
