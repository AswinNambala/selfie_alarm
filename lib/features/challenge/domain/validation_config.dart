import 'package:flutter/foundation.dart';

import 'light_profile.dart';

/// User-selectable validation sensitivity level.
enum ChallengeSensitivity {
  easy,
  normal,
  strict,
}

/// Threshold parameters for a single [LightProfile].
@immutable
class ProfileThresholds {
  const ProfileThresholds({
    required this.minFaceSizeRatio,
    required this.smileMinProb,
    required this.headTurnMinDegrees,
    required this.eyeOpenMinProb,
    required this.eyeClosedMaxProb,
    required this.requireSharpnessCheck,
    this.minSharpnessScore = 0.25,
  });

  final double minFaceSizeRatio;
  final double smileMinProb;
  final double headTurnMinDegrees;
  final double eyeOpenMinProb;
  final double eyeClosedMaxProb;
  final bool requireSharpnessCheck;
  final double minSharpnessScore;

  ProfileThresholds scaledBy(double factor) {
    // factor < 1 relaxes thresholds (easy), factor > 1 tightens them (strict).
    return ProfileThresholds(
      minFaceSizeRatio: (minFaceSizeRatio * factor).clamp(0.12, 0.35),
      smileMinProb: (smileMinProb * factor).clamp(0.20, 0.75),
      headTurnMinDegrees: (headTurnMinDegrees * factor).clamp(12.0, 32.0),
      eyeOpenMinProb: (eyeOpenMinProb * factor).clamp(0.3, 0.8),
      eyeClosedMaxProb: (eyeClosedMaxProb / factor).clamp(0.15, 0.45),
      requireSharpnessCheck: requireSharpnessCheck,
      minSharpnessScore: minSharpnessScore,
    );
  }
}

/// Single configuration object holding all validation thresholds and front-camera flags.
@immutable
class ValidationConfig {
  const ValidationConfig({
    this.bright = const ProfileThresholds(
      minFaceSizeRatio: 0.22,
      smileMinProb: 0.45,
      headTurnMinDegrees: 22.0,
      eyeOpenMinProb: 0.55,
      eyeClosedMaxProb: 0.25,
      requireSharpnessCheck: true,
      minSharpnessScore: 0.25,
    ),
    this.dim = const ProfileThresholds(
      minFaceSizeRatio: 0.18,
      smileMinProb: 0.38,
      headTurnMinDegrees: 20.0,
      eyeOpenMinProb: 0.45,
      eyeClosedMaxProb: 0.30,
      requireSharpnessCheck: true,
      minSharpnessScore: 0.15,
    ),
    this.dark = const ProfileThresholds(
      minFaceSizeRatio: 0.14,
      smileMinProb: 0.30,
      headTurnMinDegrees: 18.0,
      eyeOpenMinProb: 0.35,
      eyeClosedMaxProb: 0.35,
      requireSharpnessCheck: false,
      minSharpnessScore: 0.0,
    ),
    this.mirrorHeadYaw = true,
    this.swapEyes = true,
    this.holdDuration = const Duration(milliseconds: 700),
    this.attemptTimeout = const Duration(seconds: 20),
    this.showDebugOverlay = false,
  });

  factory ValidationConfig.forSensitivity(
    ChallengeSensitivity sensitivity, {
    bool mirrorHeadYaw = true,
    bool swapEyes = true,
    bool showDebugOverlay = false,
  }) {
    const base = ValidationConfig();
    final factor = switch (sensitivity) {
      ChallengeSensitivity.easy => 0.85,
      ChallengeSensitivity.normal => 1.0,
      ChallengeSensitivity.strict => 1.15,
    };
    return ValidationConfig(
      bright: base.bright.scaledBy(factor),
      dim: base.dim.scaledBy(factor),
      dark: base.dark.scaledBy(factor),
      mirrorHeadYaw: mirrorHeadYaw,
      swapEyes: swapEyes,
      showDebugOverlay: showDebugOverlay,
    );
  }

  final ProfileThresholds bright;
  final ProfileThresholds dim;
  final ProfileThresholds dark;

  /// Flips raw ML Kit head yaw sign for mirrored front-camera preview.
  final bool mirrorHeadYaw;

  /// Swaps raw ML Kit left/right eye probabilities for mirrored front camera.
  final bool swapEyes;

  /// Duration the live pose must hold before still capture.
  final Duration holdDuration;

  /// Maximum duration for a single challenge attempt before it counts as failed.
  final Duration attemptTimeout;

  /// Exposes live calibration metrics overlay when enabled.
  final bool showDebugOverlay;

  ProfileThresholds thresholdsFor(LightProfile profile) => switch (profile) {
        LightProfile.bright => bright,
        LightProfile.dim => dim,
        LightProfile.dark => dark,
      };

  ValidationConfig copyWith({
    ProfileThresholds? bright,
    ProfileThresholds? dim,
    ProfileThresholds? dark,
    bool? mirrorHeadYaw,
    bool? swapEyes,
    Duration? holdDuration,
    Duration? attemptTimeout,
    bool? showDebugOverlay,
  }) {
    return ValidationConfig(
      bright: bright ?? this.bright,
      dim: dim ?? this.dim,
      dark: dark ?? this.dark,
      mirrorHeadYaw: mirrorHeadYaw ?? this.mirrorHeadYaw,
      swapEyes: swapEyes ?? this.swapEyes,
      holdDuration: holdDuration ?? this.holdDuration,
      attemptTimeout: attemptTimeout ?? this.attemptTimeout,
      showDebugOverlay: showDebugOverlay ?? this.showDebugOverlay,
    );
  }
}
