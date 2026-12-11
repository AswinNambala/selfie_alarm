import 'package:flutter/foundation.dart';

import 'challenge_type.dart';
import 'face_snapshot.dart';
import 'light_profile.dart';
import 'validation_config.dart';

/// Result of evaluating a [FaceSnapshot] against a [ChallengeType].
@immutable
class ValidationResult {
  const ValidationResult({
    required this.passed,
    required this.reason,
    required this.progress,
  });

  const ValidationResult.pass([String message = 'Pose matched'])
      : passed = true,
        reason = message,
        progress = 1.0;

  const ValidationResult.fail(this.reason, {this.progress = 0.0})
      : passed = false;

  final bool passed;
  final String reason;

  /// Instantaneous closeness (0.0..1.0) to satisfying the requested pose.
  final double progress;
}

/// Pure Dart validator for all 5 selfie challenges across bright/dim/dark light profiles.
class ChallengeValidator {
  const ChallengeValidator();

  ValidationResult validate({
    required ChallengeType challenge,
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

    // 3. Sharpness / blur check (skipped in dark profile).
    if (thresholds.requireSharpnessCheck &&
        snapshot.sharpnessScore < thresholds.minSharpnessScore) {
      return const ValidationResult.fail(
        'Hold still for a clearer image',
        progress: 0.25,
      );
    }

    // Apply front-camera mirror calibration flags.
    final rawLeft = snapshot.leftEyeOpenProb;
    final rawRight = snapshot.rightEyeOpenProb;
    final leftEye = config.swapEyes ? rawRight : rawLeft;
    final rightEye = config.swapEyes ? rawLeft : rawRight;

    final rawYaw = snapshot.headEulerAngleY;
    final yaw = rawYaw == null ? null : (config.mirrorHeadYaw ? -rawYaw : rawYaw);

    switch (challenge) {
      case ChallengeType.smile:
        return _validateSmile(
          smilingProb: snapshot.smilingProb,
          leftEye: leftEye,
          rightEye: rightEye,
          thresholds: thresholds,
        );
      case ChallengeType.turnHeadLeft:
        return _validateHeadTurn(
          yaw: yaw,
          wantLeft: true,
          leftEye: leftEye,
          rightEye: rightEye,
          thresholds: thresholds,
        );
      case ChallengeType.turnHeadRight:
        return _validateHeadTurn(
          yaw: yaw,
          wantLeft: false,
          leftEye: leftEye,
          rightEye: rightEye,
          thresholds: thresholds,
        );
      case ChallengeType.winkLeftEye:
        return _validateWink(
          closedEyeProb: leftEye,
          openEyeProb: rightEye,
          eyeLabel: 'left',
          thresholds: thresholds,
        );
      case ChallengeType.winkRightEye:
        return _validateWink(
          closedEyeProb: rightEye,
          openEyeProb: leftEye,
          eyeLabel: 'right',
          thresholds: thresholds,
        );
    }
  }

  ValidationResult _validateSmile({
    required double? smilingProb,
    required double? leftEye,
    required double? rightEye,
    required ProfileThresholds thresholds,
  }) {
    if (!_bothEyesOpen(leftEye, rightEye, thresholds.eyeOpenMinProb)) {
      return const ValidationResult.fail(
        'Keep both eyes open',
        progress: 0.35,
      );
    }
    final smile = smilingProb ?? 0.0;
    if (smile >= thresholds.smileMinProb) {
      return const ValidationResult.pass('Great smile!');
    }
    return ValidationResult.fail(
      'Give a bigger smile',
      progress: (smile / thresholds.smileMinProb).clamp(0.0, 0.95),
    );
  }

  ValidationResult _validateHeadTurn({
    required double? yaw,
    required bool wantLeft,
    required double? leftEye,
    required double? rightEye,
    required ProfileThresholds thresholds,
  }) {
    if (!_bothEyesOpen(leftEye, rightEye, thresholds.eyeOpenMinProb)) {
      return const ValidationResult.fail(
        'Keep both eyes open',
        progress: 0.35,
      );
    }
    if (yaw == null) {
      return const ValidationResult.fail('Center your face');
    }

    // Convention after mirroring: negative yaw = turning left, positive = turning right.
    final signedProgress = wantLeft ? -yaw : yaw;
    if (signedProgress >= thresholds.headTurnMinDegrees) {
      return ValidationResult.pass(
        wantLeft ? 'Head turned left' : 'Head turned right',
      );
    }
    if (signedProgress < -10) {
      return ValidationResult.fail(
        wantLeft ? 'Turn the other way (left)' : 'Turn the other way (right)',
        progress: 0.1,
      );
    }
    return ValidationResult.fail(
      wantLeft ? 'Turn your head further left' : 'Turn your head further right',
      progress: (signedProgress / thresholds.headTurnMinDegrees).clamp(0.0, 0.95),
    );
  }

  ValidationResult _validateWink({
    required double? closedEyeProb,
    required double? openEyeProb,
    required String eyeLabel,
    required ProfileThresholds thresholds,
  }) {
    if (closedEyeProb == null || openEyeProb == null) {
      return const ValidationResult.fail('Face the camera directly');
    }

    final closedOk = closedEyeProb <= thresholds.eyeClosedMaxProb;
    final openOk = openEyeProb >= thresholds.eyeOpenMinProb;

    if (closedOk && openOk) {
      return ValidationResult.pass('Nice $eyeLabel wink!');
    }
    if (!openOk && closedOk) {
      return const ValidationResult.fail(
        'Keep your other eye open',
        progress: 0.5,
      );
    }
    final closeness =
        ((1.0 - closedEyeProb) / (1.0 - thresholds.eyeClosedMaxProb))
            .clamp(0.0, 0.9);
    return ValidationResult.fail(
      'Close your $eyeLabel eye',
      progress: closeness,
    );
  }

  bool _bothEyesOpen(double? leftEye, double? rightEye, double minProb) {
    if (leftEye == null || rightEye == null) return false;
    return leftEye >= minProb && rightEye >= minProb;
  }
}
