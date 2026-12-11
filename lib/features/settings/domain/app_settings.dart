import 'package:flutter/foundation.dart';

import '../../challenge/domain/challenge_type.dart';
import '../../challenge/domain/validation_config.dart';

/// Immutable user preferences for challenges, sensitivity, calibration, and onboarding.
@immutable
class AppSettings {
  const AppSettings({
    this.enabledChallenges = const {
      ChallengeType.smile,
      ChallengeType.turnHeadLeft,
      ChallengeType.turnHeadRight,
      ChallengeType.winkLeftEye,
      ChallengeType.winkRightEye,
    },
    this.sensitivity = ChallengeSensitivity.normal,
    this.onboardingCompleted = false,
    this.showDebugOverlay = false,
    this.mirrorHeadYaw = true,
    this.swapEyes = true,
    this.lastChallenge,
  });

  final Set<ChallengeType> enabledChallenges;
  final ChallengeSensitivity sensitivity;
  final bool onboardingCompleted;
  final bool showDebugOverlay;
  final bool mirrorHeadYaw;
  final bool swapEyes;
  final ChallengeType? lastChallenge;

  ValidationConfig toValidationConfig() {
    return ValidationConfig.forSensitivity(
      sensitivity,
      mirrorHeadYaw: mirrorHeadYaw,
      swapEyes: swapEyes,
      showDebugOverlay: showDebugOverlay,
    );
  }

  AppSettings copyWith({
    Set<ChallengeType>? enabledChallenges,
    ChallengeSensitivity? sensitivity,
    bool? onboardingCompleted,
    bool? showDebugOverlay,
    bool? mirrorHeadYaw,
    bool? swapEyes,
    ChallengeType? lastChallenge,
  }) {
    return AppSettings(
      enabledChallenges: enabledChallenges ?? this.enabledChallenges,
      sensitivity: sensitivity ?? this.sensitivity,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      showDebugOverlay: showDebugOverlay ?? this.showDebugOverlay,
      mirrorHeadYaw: mirrorHeadYaw ?? this.mirrorHeadYaw,
      swapEyes: swapEyes ?? this.swapEyes,
      lastChallenge: lastChallenge ?? this.lastChallenge,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        setEquals(other.enabledChallenges, enabledChallenges) &&
        other.sensitivity == sensitivity &&
        other.onboardingCompleted == onboardingCompleted &&
        other.showDebugOverlay == showDebugOverlay &&
        other.mirrorHeadYaw == mirrorHeadYaw &&
        other.swapEyes == swapEyes &&
        other.lastChallenge == lastChallenge;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(enabledChallenges),
        sensitivity,
        onboardingCompleted,
        showDebugOverlay,
        mirrorHeadYaw,
        swapEyes,
        lastChallenge,
      );
}
