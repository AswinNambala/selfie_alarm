import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/photo_cache_cleaner.dart';
import '../../ringing/presentation/ringing_providers.dart';
import '../domain/challenge_type.dart';
import '../domain/challenge_validator.dart';
import '../domain/face_snapshot.dart';
import '../domain/light_profile.dart';
import '../domain/validation_config.dart';
import 'challenge_providers.dart';

enum ChallengeAttemptOutcome {
  active,
  readyToCaptureStill,
  passed,
  failed,
}

@immutable
class ChallengeState {
  const ChallengeState({
    this.challenge = ChallengeType.smile,
    this.lightProfile = LightProfile.bright,
    this.config = const ValidationConfig(),
    this.liveSnapshot,
    this.liveResult,
    this.holdProgress = 0.0,
    this.remainingSeconds = 20,
    this.isCapturingStill = false,
    this.fillLightActive = false,
    this.outcome = ChallengeAttemptOutcome.active,
    this.failureReason,
  });

  final ChallengeType challenge;
  final LightProfile lightProfile;
  final ValidationConfig config;
  final FaceSnapshot? liveSnapshot;
  final ValidationResult? liveResult;

  /// Progress (0.0..1.0) of holding the smile before still capture.
  final double holdProgress;
  final int remainingSeconds;
  final bool isCapturingStill;

  /// Latched ON once dark lighting is detected so screen illumination never
  /// triggers an on/off blink feedback loop.
  final bool fillLightActive;
  final ChallengeAttemptOutcome outcome;
  final String? failureReason;

  ChallengeState copyWith({
    ChallengeType? challenge,
    LightProfile? lightProfile,
    ValidationConfig? config,
    FaceSnapshot? liveSnapshot,
    ValidationResult? liveResult,
    double? holdProgress,
    int? remainingSeconds,
    bool? isCapturingStill,
    bool? fillLightActive,
    ChallengeAttemptOutcome? outcome,
    String? failureReason,
    bool clearFailureReason = false,
  }) {
    return ChallengeState(
      challenge: challenge ?? this.challenge,
      lightProfile: lightProfile ?? this.lightProfile,
      config: config ?? this.config,
      liveSnapshot: liveSnapshot ?? this.liveSnapshot,
      liveResult: liveResult ?? this.liveResult,
      holdProgress: holdProgress ?? this.holdProgress,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      isCapturingStill: isCapturingStill ?? this.isCapturingStill,
      fillLightActive: fillLightActive ?? this.fillLightActive,
      outcome: outcome ?? this.outcome,
      failureReason:
          clearFailureReason ? null : (failureReason ?? this.failureReason),
    );
  }
}

/// ViewModel managing the live smile challenge attempt, hold timer, fill light, and still verification.
class ChallengeViewModel extends Notifier<ChallengeState> {
  DateTime? _holdStartedAt;

  @override
  ChallengeState build() {
    final currentConfig = ref.read(validationConfigProvider);
    return ChallengeState(
      challenge: ChallengeType.smile,
      config: currentConfig,
      remainingSeconds: currentConfig.attemptTimeout.inSeconds,
    );
  }

  void startAttempt(
    ChallengeType challenge, {
    ValidationConfig? configOverride,
    DateTime? now,
  }) {
    _holdStartedAt = null;
    final referenceNow = now ?? DateTime.now();
    final ValidationConfig cfg =
        configOverride ?? ref.read(validationConfigProvider);
    final initialProfile = LuminanceAnalyzer.initialProfileForTime(referenceNow);

    state = ChallengeState(
      challenge: ChallengeType.smile,
      lightProfile: initialProfile,
      config: cfg,
      remainingSeconds: cfg.attemptTimeout.inSeconds,
      fillLightActive: initialProfile == LightProfile.dark,
      outcome: ChallengeAttemptOutcome.active,
    );
  }

  /// Processes a throttled live camera frame snapshot.
  /// Returns true when the smile has held for [ValidationConfig.holdDuration] and a still should be captured.
  bool processLiveSnapshot(
    FaceSnapshot snapshot, {
    DateTime? now,
  }) {
    if (state.outcome != ChallengeAttemptOutcome.active ||
        state.isCapturingStill) {
      return false;
    }

    final referenceNow = now ?? DateTime.now();
    final measuredProfile = LuminanceAnalyzer.classify(
      snapshot.luminance,
      alarmTime: referenceNow,
    );
    // Latch fill light ON once dark lighting is detected so the screen's own
    // light never turns it off again and causes blinking.
    final latchedFillLight =
        state.fillLightActive || measuredProfile == LightProfile.dark;
    final effectiveProfile =
        latchedFillLight ? LightProfile.dark : measuredProfile;

    final validator = ref.read(challengeValidatorProvider);
    final result = validator.validate(
      challenge: ChallengeType.smile,
      snapshot: snapshot,
      lightProfile: effectiveProfile,
      config: state.config,
    );

    double holdProgress = 0.0;
    var nextOutcome = ChallengeAttemptOutcome.active;

    if (result.passed) {
      _holdStartedAt ??= referenceNow;
      final heldMs = referenceNow.difference(_holdStartedAt!).inMilliseconds;
      final targetMs = state.config.holdDuration.inMilliseconds;
      holdProgress = (heldMs / targetMs).clamp(0.0, 1.0);
      if (heldMs >= targetMs) {
        nextOutcome = ChallengeAttemptOutcome.readyToCaptureStill;
      }
    } else {
      _holdStartedAt = null;
      holdProgress = 0.0;
    }

    state = state.copyWith(
      lightProfile: effectiveProfile,
      liveSnapshot: snapshot,
      liveResult: result,
      holdProgress: holdProgress,
      fillLightActive: latchedFillLight,
      outcome: nextOutcome,
      isCapturingStill:
          nextOutcome == ChallengeAttemptOutcome.readyToCaptureStill,
    );

    return nextOutcome == ChallengeAttemptOutcome.readyToCaptureStill;
  }

  /// Re-runs [ChallengeValidator] on the captured still image.
  /// Always deletes failed photos immediately; deletes successful photos as soon as alarm stops.
  Future<bool> evaluateCapturedStill({
    required FaceSnapshot stillSnapshot,
    String? capturedPhotoPath,
  }) async {
    final validator = ref.read(challengeValidatorProvider);
    final cacheStore = ref.read(photoCacheStoreProvider);
    final result = validator.validate(
      challenge: ChallengeType.smile,
      snapshot: stillSnapshot,
      lightProfile: state.lightProfile,
      config: state.config,
    );

    if (result.passed) {
      await ref.read(ringingViewModelProvider.notifier).completeChallengePassed();
      await cacheStore.deleteFile(capturedPhotoPath);
      state = state.copyWith(
        isCapturingStill: false,
        outcome: ChallengeAttemptOutcome.passed,
        holdProgress: 1.0,
        liveResult: result,
      );
      return true;
    }

    // Privacy rule: delete failed-attempt photo immediately after validation.
    await cacheStore.deleteFile(capturedPhotoPath);
    ref.read(ringingViewModelProvider.notifier).recordFailedAttempt(result.reason);
    state = state.copyWith(
      isCapturingStill: false,
      outcome: ChallengeAttemptOutcome.failed,
      failureReason: result.reason,
      liveResult: result,
    );
    return false;
  }

  void tickCountdown() {
    if (state.outcome != ChallengeAttemptOutcome.active &&
        state.outcome != ChallengeAttemptOutcome.readyToCaptureStill) {
      return;
    }
    final next = state.remainingSeconds - 1;
    if (next <= 0) {
      handleTimeout();
    } else {
      state = state.copyWith(remainingSeconds: next);
    }
  }

  void handleTimeout() {
    if (state.outcome == ChallengeAttemptOutcome.passed ||
        state.outcome == ChallengeAttemptOutcome.failed) {
      return;
    }
    const reason = '20s timer expired';
    ref.read(ringingViewModelProvider.notifier).recordFailedAttempt(reason);
    state = state.copyWith(
      remainingSeconds: 0,
      isCapturingStill: false,
      outcome: ChallengeAttemptOutcome.failed,
      failureReason: reason,
    );
  }
}
