import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/alarm.dart';
import '../domain/next_occurrence_calculator.dart';
import 'alarm_providers.dart';

@immutable
class AlarmListState {
  const AlarmListState({
    this.alarms = const <Alarm>[],
  });

  final List<Alarm> alarms;

  /// Returns the earliest next trigger across all enabled alarms, or null.
  DateTime? nextActiveAlarmTime({DateTime? now}) {
    DateTime? earliest;
    for (final alarm in alarms) {
      if (!alarm.isEnabled) continue;
      final candidate = NextOccurrenceCalculator.nextTrigger(alarm, now: now);
      if (earliest == null || candidate.isBefore(earliest)) {
        earliest = candidate;
      }
    }
    return earliest;
  }

  AlarmListState copyWith({
    List<Alarm>? alarms,
  }) {
    return AlarmListState(
      alarms: alarms ?? this.alarms,
    );
  }
}

/// ViewModel for the alarm list screen.
class AlarmListViewModel extends AsyncNotifier<AlarmListState> {
  StreamSubscription<List<Alarm>>? _subscription;

  @override
  Future<AlarmListState> build() async {
    final repository = ref.watch(alarmRepositoryProvider);

    await _subscription?.cancel();
    _subscription = repository.watchAlarms().listen(
      (alarms) {
        state = AsyncData(AlarmListState(alarms: alarms));
      },
      onError: (Object error, StackTrace stackTrace) {
        state = AsyncError(error, stackTrace);
      },
    );
    ref.onDispose(() => _subscription?.cancel());

    final initial = await repository.getAlarms();
    return AlarmListState(alarms: initial);
  }

  Future<void> toggleAlarm(Alarm alarm, {required bool isEnabled}) async {
    final toggleUseCase = ref.read(toggleAlarmUseCaseProvider);
    await toggleUseCase(alarm, isEnabled: isEnabled);
  }

  Future<void> deleteAlarm(int alarmId) async {
    final deleteUseCase = ref.read(deleteAlarmUseCaseProvider);
    await deleteUseCase(alarmId);
  }
}
