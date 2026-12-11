import 'package:flutter/foundation.dart';

import 'challenge_type.dart';
import 'face_snapshot.dart';
import 'light_profile.dart';
import 'validation_config.dart';

/// Result of evaluating a [FaceSnapshot] for the smile selfie challenge.
@immutable
class ValidationResult {
  const ValidationResult({
    required this.passed,
    required this.reason,
    required this.progress,
  });

  const ValidationResult.pass([String message = 'Great smile!'])
      : passed = true,
        reason = message,
        progress = 1.0;

  const ValidationResult.fail(this.reason, {this.progress = 0.0})
      : passed = false;

  final bool passed;
  final String reason;

  /// Instantaneous closeness (0.0..1.0) to satisfying the smile threshold.
  final double progress;
}

/// Pure Dart validator for the smile challenge across bright/dim/dark light profiles.
class ChallengeValidator {
  const ChallengeValidator();

  ValidationResult validate({
    ChallengeType challenge = ChallengeType.smile,
    required FaceSnapshot snapshot,
    required LightProfile lightProfile,
    ValidationConfig config = const ValidationConfig(),
  }) {
    // 1. Exactly one face is ALWAYS required, even in dark profile.
    if (snapshot.faceCount == 0) {
      return const ValidationResult.fail('No face detected');
    }
    if (snapshot.faceCount > 1) {
      return const ValidationResult.fail('Only one face allowed');
    }

    final thresholds = config.thresholdsFor(lightProfile);

    // 2. Minimum face size check.
    if (snapshot.faceSizeRatio < thresholds.minFaceSizeRatio) {
      final ratioProgress =
          (snapshot.faceSizeRatio / thresholds.minFaceSizeRatio)
              .clamp(0.0, 0.6);
      return ValidationResult.fail(
        'Move closer to the camera',
        progress: ratioProgress,
      );
    }

    // 3. Both eyes open check.
    final leftEye = snapshot.leftEyeOpenProb;
    final rightEye = snapshot.rightEyeOpenProb;
    if (leftEye == null ||
        rightEye == null ||
        leftEye < thresholds.eyeOpenMinProb ||
        rightEye < thresholds.eyeOpenMinProb) {
      return const ValidationResult.fail(
        'Keep both eyes open',
        progress: 0.35,
      );
    }

    // 4. Easy smile check.
    final smile = snapshot.smilingProb ?? 0.0;
    if (smile >= thresholds.smileMinProb) {
      return const ValidationResult.pass();
    }
    return ValidationResult.fail(
      'Smile naturally',
      progress: (smile / thresholds.smileMinProb).clamp(0.0, 0.95),
    );
  }
}
