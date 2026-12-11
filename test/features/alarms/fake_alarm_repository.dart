import 'dart:async';

import 'package:selfie_alarm/features/alarms/domain/alarm.dart';
import 'package:selfie_alarm/features/alarms/domain/alarm_repository.dart';
import 'package:selfie_alarm/features/alarms/domain/alarm_scheduler_port.dart';

class FakeAlarmRepository implements AlarmRepository {
  FakeAlarmRepository([List<Alarm>? initial]) {
    if (initial != null) {
      for (final alarm in initial) {
        final id = alarm.id ?? _nextId++;
        if (id >= _nextId) _nextId = id + 1;
        _store[id] = alarm.copyWith(id: id);
      }
    }
  }

  int _nextId = 1;
  final Map<int, Alarm> _store = {};
  final _controller = StreamController<List<Alarm>>.broadcast();
  final List<({int alarmId, DateTime dismissedAt, int failedAttempts})>
      emergencyLogs = [];

  List<Alarm> _sorted() {
    final list = _store.values.toList()
      ..sort((a, b) {
        final h = a.hour.compareTo(b.hour);
        if (h != 0) return h;
        final m = a.minute.compareTo(b.minute);
        if (m != 0) return m;
        return (a.id ?? 0).compareTo(b.id ?? 0);
      });
    return list;
  }

  void _emit() {
    if (!_controller.isClosed) {
      _controller.add(_sorted());
    }
  }

  @override
  Stream<List<Alarm>> watchAlarms() => _controller.stream;

  @override
  Future<List<Alarm>> getAlarms() async => _sorted();

  @override
  Future<Alarm?> getAlarmById(int id) async => _store[id];

  @override
  Future<Alarm> saveAlarm(Alarm alarm) async {
    final id = alarm.id ?? _nextId++;
    final saved = alarm.copyWith(id: id);
    _store[id] = saved;
    _emit();
    return saved;
  }

  @override
  Future<void> deleteAlarm(int id) async {
    _store.remove(id);
    _emit();
  }

  @override
  Future<void> setAlarmEnabled(int id, {required bool isEnabled}) async {
    final existing = _store[id];
    if (existing == null) return;
    _store[id] = existing.copyWith(isEnabled: isEnabled);
    _emit();
  }

  @override
  Future<void> logEmergencyDismiss({
    required int alarmId,
    required DateTime dismissedAt,
    required int failedAttempts,
  }) async {
    emergencyLogs.add((
      alarmId: alarmId,
      dismissedAt: dismissedAt,
      failedAttempts: failedAttempts,
    ));
  }

  Future<void> dispose() => _controller.close();
}

class FakeAlarmSchedulerPort implements AlarmSchedulerPort {
  final Map<int, DateTime> scheduled = {};
  final List<int> cancelledIds = [];

  @override
  Future<void> scheduleAlarm(Alarm alarm, DateTime triggerAt) async {
    if (alarm.id != null) {
      scheduled[alarm.id!] = triggerAt;
    }
  }

  @override
  Future<void> cancelAlarm(int alarmId) async {
    scheduled.remove(alarmId);
    cancelledIds.add(alarmId);
  }
}
