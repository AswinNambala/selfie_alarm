import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/native_alarm_channel.dart';
import '../../../core/utils/photo_cache_cleaner.dart';
import '../../alarms/domain/next_occurrence_calculator.dart';
import '../../alarms/presentation/alarm_providers.dart';
import '../../challenge/domain/challenge_type.dart';
import '../../settings/presentation/settings_providers.dart';
import '../domain/ringing_timeout_policy.dart';
import 'ringing_providers.dart';

enum RingingPhase {
  loading,
  ringing,
  unlocking,
  challenging,
  completed,
  emergencyDismissed,
  timedOut,
}

@immutable
class RingingState {
  const RingingState({
    this.alarm,
    this.challenge = ChallengeType.smile,
    this.failedAttempts = 0,
    this.phase = RingingPhase.loading,
    this.lastFailureReason,
    this.errorMessage,
  });

  static const int emergencyOffThreshold = 2;

  final PendingRingingAlarm? alarm;
  final ChallengeType challenge;
  final int failedAttempts;
  final RingingPhase phase;
  final String? lastFailureReason;
  final String? errorMessage;

  bool get showEmergencyOff => failedAttempts >= emergencyOffThreshold;

  RingingState copyWith({
    PendingRingingAlarm? alarm,
    ChallengeType? challenge,
    int? failedAttempts,
    RingingPhase? phase,
    String? lastFailureReason,
    bool clearFailureReason = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return RingingState(
      alarm: alarm ?? this.alarm,
      challenge: challenge ?? this.challenge,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      phase: phase ?? this.phase,
      lastFailureReason: clearFailureReason
          ? null
          : (lastFailureReason ?? this.lastFailureReason),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// ViewModel orchestrating the lock-screen ringing flow, attempts, and dismissal.
class RingingViewModel extends Notifier<RingingState> {
  ChallengeType? _lastPickedChallenge;

  @override
  RingingState build() => const RingingState();

  /// Loads the currently ringing native alarm and selects ONE challenge for it.
  /// Retries reuse the same challenge until the alarm ends.
  Future<void> initialize({
    Set<ChallengeType>? enabledChallenges,
    DateTime? now,
  }) async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    final picker = ref.read(challengePickerProvider);
    final pending = await bridge.getPendingRingingAlarm();
    final referenceNow = now ?? DateTime.now();

    if (pending != null &&
        RingingTimeoutPolicy.hasTimedOut(
          startedAt: pending.startedAt,
          now: referenceNow,
        )) {
      state = state.copyWith(
        alarm: pending,
        phase: RingingPhase.timedOut,
      );
      return;
    }

    // Keep the exact same challenge if already initialized for the same alarm.
    final isSameAlarm =
        state.alarm != null && pending != null && state.alarm!.id == pending.id;
    final settings = ref.read(settingsViewModelProvider).value;
    final pool = enabledChallenges ??
        settings?.enabledChallenges ??
        ChallengeType.values.toSet();
    final previousChallenge = _lastPickedChallenge ?? settings?.lastChallenge;
    final chosenChallenge = isSameAlarm
        ? state.challenge
        : picker.pick(
            enabledChallenges: pool,
            previous: previousChallenge,
          );
    _lastPickedChallenge = chosenChallenge;
    if (!isSameAlarm && settings != null) {
      await ref
          .read(settingsViewModelProvider.notifier)
          .recordLastChallenge(chosenChallenge);
    }

    state = RingingState(
      alarm: pending ??
          PendingRingingAlarm(
            id: AlarmSchedulerFallback.fallbackId,
            hour: referenceNow.hour,
            minute: referenceNow.minute,
            label: 'Alarm',
            repeatDaysBitmask: 0,
            startedAtMillis: referenceNow.millisecondsSinceEpoch,
          ),
      challenge: chosenChallenge,
      failedAttempts: isSameAlarm ? state.failedAttempts : 0,
      phase: RingingPhase.ringing,
    );
  }

  /// Requests keyguard dismissal so the camera challenge can open cleanly.
  /// Alarm continues ringing throughout unlock and retries.
  Future<bool> requestTakeSelfie() async {
    state = state.copyWith(phase: RingingPhase.unlocking, clearError: true);
    final bridge = ref.read(nativeAlarmBridgeProvider);
    final unlocked = await bridge.requestDismissKeyguard();
    if (unlocked) {
      state = state.copyWith(phase: RingingPhase.challenging);
      return true;
    }
    state = state.copyWith(
      phase: RingingPhase.ringing,
      errorMessage: 'Unlock your phone to take the selfie.',
    );
    return false;
  }

  /// Records a failed selfie challenge attempt (bad pose or 20s timer expiry).
  void recordFailedAttempt(String reason) {
    state = state.copyWith(
      failedAttempts: state.failedAttempts + 1,
      phase: RingingPhase.ringing,
      lastFailureReason: reason,
    );
  }

  /// Called when the live selfie challenge passes on both live and still validation.
  Future<void> completeChallengePassed({DateTime? now}) async {
    await _finishAlarm(
      reason: 'challenge_passed',
      finalPhase: RingingPhase.completed,
      now: now,
    );
  }

  /// Called only after 2 failed attempts when the user holds Emergency Off for 2s.
  Future<void> triggerEmergencyOff({DateTime? now}) async {
    if (!state.showEmergencyOff) return;
    final alarmId = state.alarm?.id ?? -1;
    final timestamp = now ?? DateTime.now();

    if (alarmId > 0 && !(state.alarm?.isTestAlarm ?? false)) {
      await ref.read(alarmRepositoryProvider).logEmergencyDismiss(
            alarmId: alarmId,
            dismissedAt: timestamp,
            failedAttempts: state.failedAttempts,
          );
    }

    await _finishAlarm(
      reason: 'emergency_off',
      finalPhase: RingingPhase.emergencyDismissed,
      now: timestamp,
    );
  }

  Future<void> cleanupPhotoCache() async {
    await ref.read(photoCacheStoreProvider).clearAll();
  }

  Future<void> _finishAlarm({
    required String reason,
    required RingingPhase finalPhase,
    DateTime? now,
  }) async {
    final alarm = state.alarm;
    final alarmId = alarm?.id ?? -1;
    final bridge = ref.read(nativeAlarmBridgeProvider);
    final repo = ref.read(alarmRepositoryProvider);
    final scheduler = ref.read(alarmSchedulerPortProvider);

    await bridge.stopRinging(alarmId: alarmId, reason: reason);
    await ref.read(photoCacheStoreProvider).clearAll();

    if (alarm != null && alarm.id > 0 && !alarm.isTestAlarm) {
      final stored = await repo.getAlarmById(alarm.id);
      if (stored != null) {
        if (stored.isRepeating) {
          final nextTrigger = NextOccurrenceCalculator.nextTrigger(
            stored,
            now: (now ?? DateTime.now()).add(const Duration(minutes: 1)),
          );
          await scheduler.scheduleAlarm(stored, nextTrigger);
        } else {
          await repo.setAlarmEnabled(stored.id!, isEnabled: false);
        }
      }
    }

    state = state.copyWith(phase: finalPhase, clearError: true);
  }
}

abstract final class AlarmSchedulerFallback {
  static const int fallbackId = -1;
}
