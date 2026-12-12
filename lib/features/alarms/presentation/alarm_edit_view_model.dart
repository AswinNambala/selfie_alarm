import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/native_alarm_channel.dart';
import '../domain/alarm.dart';
import 'alarm_providers.dart';

@immutable
class AlarmEditState {
  const AlarmEditState({
    this.id,
    this.hour = 7,
    this.minute = 0,
    this.label = '',
    this.isEnabled = true,
    this.repeatDays = const <int>{},
    this.soundUri,
    this.soundTitle,
    this.vibrate = true,
    this.gradualVolume = true,
    this.isSaving = false,
    this.isLoading = false,
    this.errorMessage,
  });

  final int? id;
  final int hour;
  final int minute;
  final String label;
  final bool isEnabled;
  final Set<int> repeatDays;
  final String? soundUri;
  final String? soundTitle;
  final bool vibrate;
  final bool gradualVolume;
  final bool isSaving;
  final bool isLoading;
  final String? errorMessage;

  bool get isEditing => id != null;
  bool get hasCustomSound => soundUri != null && soundUri!.isNotEmpty;

  Alarm toAlarm() {
    return Alarm(
      id: id,
      hour: hour,
      minute: minute,
      label: label.trim(),
      isEnabled: isEnabled,
      repeatDays: repeatDays,
      soundUri: soundUri,
      vibrate: vibrate,
      gradualVolume: gradualVolume,
    );
  }

  AlarmEditState copyWith({
    int? id,
    bool clearId = false,
    int? hour,
    int? minute,
    String? label,
    bool? isEnabled,
    Set<int>? repeatDays,
    String? soundUri,
    String? soundTitle,
    bool clearSoundUri = false,
    bool? vibrate,
    bool? gradualVolume,
    bool? isSaving,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AlarmEditState(
      id: clearId ? null : (id ?? this.id),
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      isEnabled: isEnabled ?? this.isEnabled,
      repeatDays: repeatDays ?? this.repeatDays,
      soundUri: clearSoundUri ? null : (soundUri ?? this.soundUri),
      soundTitle: clearSoundUri ? null : (soundTitle ?? this.soundTitle),
      vibrate: vibrate ?? this.vibrate,
      gradualVolume: gradualVolume ?? this.gradualVolume,
      isSaving: isSaving ?? this.isSaving,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// ViewModel for creating and editing an alarm.
class AlarmEditViewModel extends Notifier<AlarmEditState> {
  @override
  AlarmEditState build() => const AlarmEditState();

  void initForCreate({DateTime? now}) {
    final reference = (now ?? DateTime.now()).add(const Duration(minutes: 5));
    state = AlarmEditState(
      hour: reference.hour,
      minute: reference.minute,
    );
  }

  Future<void> loadAlarm(int alarmId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    final repo = ref.read(alarmRepositoryProvider);
    final existing = await repo.getAlarmById(alarmId);
    if (existing == null) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Alarm not found.',
      );
      return;
    }
    String? resolvedTitle;
    if (existing.soundUri != null && existing.soundUri!.isNotEmpty) {
      try {
        resolvedTitle = await ref
            .read(nativeAlarmBridgeProvider)
            .getRingtoneTitle(existing.soundUri);
      } catch (_) {
        resolvedTitle = 'Custom ringtone';
      }
    }
    state = AlarmEditState(
      id: existing.id,
      hour: existing.hour,
      minute: existing.minute,
      label: existing.label,
      isEnabled: existing.isEnabled,
      repeatDays: Set<int>.from(existing.repeatDays),
      soundUri: existing.soundUri,
      soundTitle: resolvedTitle,
      vibrate: existing.vibrate,
      gradualVolume: existing.gradualVolume,
    );
  }

  void setTime({required int hour, required int minute}) {
    state = state.copyWith(hour: hour, minute: minute);
  }

  void setLabel(String label) {
    state = state.copyWith(label: label);
  }

  void toggleRepeatDay(int day) {
    final next = Set<int>.from(state.repeatDays);
    if (!next.add(day)) {
      next.remove(day);
    }
    state = state.copyWith(repeatDays: next);
  }

  void setSoundUri(String? uri, {String? title}) {
    if (uri == null || uri.isEmpty) {
      state = state.copyWith(clearSoundUri: true);
    } else {
      state = state.copyWith(soundUri: uri, soundTitle: title);
    }
  }

  Future<void> pickSystemRingtone() async {
    final picked = await ref
        .read(nativeAlarmBridgeProvider)
        .pickSystemRingtone(currentUri: state.soundUri);
    if (picked != null) {
      state = state.copyWith(soundUri: picked.uri, soundTitle: picked.title);
    }
  }

  Future<void> pickAudioFile() async {
    final picked = await ref.read(nativeAlarmBridgeProvider).pickAudioFile();
    if (picked != null) {
      state = state.copyWith(soundUri: picked.uri, soundTitle: picked.title);
    }
  }

  void setVibrate(bool vibrate) {
    state = state.copyWith(vibrate: vibrate);
  }

  void setGradualVolume(bool gradualVolume) {
    state = state.copyWith(gradualVolume: gradualVolume);
  }

  Future<Alarm?> save() async {
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final saveUseCase = ref.read(saveAlarmUseCaseProvider);
      final saved = await saveUseCase(state.toAlarm());
      state = state.copyWith(id: saved.id, isSaving: false);
      return saved;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Could not save alarm: $e',
      );
      return null;
    }
  }

  Future<bool> delete() async {
    final alarmId = state.id;
    if (alarmId == null) return false;
    state = state.copyWith(isSaving: true, clearError: true);
    try {
      final deleteUseCase = ref.read(deleteAlarmUseCaseProvider);
      await deleteUseCase(alarmId);
      state = state.copyWith(isSaving: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: 'Could not delete alarm: $e',
      );
      return false;
    }
  }
}
