import 'package:flutter/foundation.dart';

import 'light_profile.dart';

/// Threshold parameters for a single [LightProfile].
@immutable
class ProfileThresholds {
  const ProfileThresholds({
    required this.minFaceSizeRatio,
    required this.smileMinProb,
    required this.eyeOpenMinProb,
  });

  final double minFaceSizeRatio;
  final double smileMinProb;
  final double eyeOpenMinProb;
}

/// Easy, forgiving smile validation thresholds across bright, dim, and dark lighting.
@immutable
class ValidationConfig {
  const ValidationConfig({
    this.bright = const ProfileThresholds(
      minFaceSizeRatio: 0.16,
      smileMinProb: 0.30,
      eyeOpenMinProb: 0.30,
    ),
    this.dim = const ProfileThresholds(
      minFaceSizeRatio: 0.14,
      smileMinProb: 0.25,
      eyeOpenMinProb: 0.25,
    ),
    this.dark = const ProfileThresholds(
      minFaceSizeRatio: 0.12,
      smileMinProb: 0.20,
      eyeOpenMinProb: 0.20,
    ),
    this.holdDuration = const Duration(milliseconds: 450),
    this.attemptTimeout = const Duration(seconds: 20),
  });

  final ProfileThresholds bright;
  final ProfileThresholds dim;
  final ProfileThresholds dark;

  /// Duration the live smile must hold before still capture.
  final Duration holdDuration;

  /// Maximum duration for a single challenge attempt before it counts as failed.
  final Duration attemptTimeout;

  ProfileThresholds thresholdsFor(LightProfile profile) => switch (profile) {
        LightProfile.bright => bright,
        LightProfile.dim => dim,
        LightProfile.dark => dark,
      };
}
