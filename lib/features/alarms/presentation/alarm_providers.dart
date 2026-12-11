import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/native_alarm_channel.dart';
import '../data/alarm_database.dart';
import '../data/drift_alarm_repository.dart';
import '../domain/alarm_repository.dart';
import '../domain/alarm_scheduler_port.dart';
import '../domain/alarm_use_cases.dart';
import 'alarm_edit_view_model.dart';
import 'alarm_list_view_model.dart';

final alarmDatabaseProvider = Provider<AlarmDatabase>((ref) {
  final db = AlarmDatabase();
  ref.onDispose(db.close);
  return db;
});

final alarmRepositoryProvider = Provider<AlarmRepository>((ref) {
  return DriftAlarmRepository(ref.watch(alarmDatabaseProvider));
});

final alarmSchedulerPortProvider = Provider<AlarmSchedulerPort>((ref) {
  return NativeAlarmSchedulerPort(ref.watch(nativeAlarmBridgeProvider));
});

final saveAlarmUseCaseProvider = Provider<SaveAlarmUseCase>((ref) {
  return SaveAlarmUseCase(
    repository: ref.watch(alarmRepositoryProvider),
    scheduler: ref.watch(alarmSchedulerPortProvider),
  );
});

final toggleAlarmUseCaseProvider = Provider<ToggleAlarmUseCase>((ref) {
  return ToggleAlarmUseCase(
    repository: ref.watch(alarmRepositoryProvider),
    scheduler: ref.watch(alarmSchedulerPortProvider),
  );
});

final deleteAlarmUseCaseProvider = Provider<DeleteAlarmUseCase>((ref) {
  return DeleteAlarmUseCase(
    repository: ref.watch(alarmRepositoryProvider),
    scheduler: ref.watch(alarmSchedulerPortProvider),
  );
});

final alarmListViewModelProvider =
    AsyncNotifierProvider<AlarmListViewModel, AlarmListState>(
  AlarmListViewModel.new,
);

final alarmEditViewModelProvider =
    NotifierProvider<AlarmEditViewModel, AlarmEditState>(
  AlarmEditViewModel.new,
);
