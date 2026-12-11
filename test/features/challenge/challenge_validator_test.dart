import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/features/challenge/domain/challenge_type.dart';
import 'package:selfie_alarm/features/challenge/domain/challenge_validator.dart';
import 'package:selfie_alarm/features/challenge/domain/face_snapshot.dart';
import 'package:selfie_alarm/features/challenge/domain/light_profile.dart';
import 'package:selfie_alarm/features/challenge/domain/validation_config.dart';

void main() {
  const validator = ChallengeValidator();
  // Use unmirrored config for deterministic base matrix, then explicitly test mirroring flags.
  const baseConfig = ValidationConfig(
    mirrorHeadYaw: false,
    swapEyes: false,
  );

  FaceSnapshot passingSnapshotFor(
    ChallengeType challenge,
    LightProfile profile,
  ) {
    final thresholds = baseConfig.thresholdsFor(profile);
    final faceSize = thresholds.minFaceSizeRatio + 0.05;
    final openEye = (thresholds.eyeOpenMinProb + 0.15).clamp(0.0, 1.0);
    final closedEye = (thresholds.eyeClosedMaxProb - 0.1).clamp(0.0, 1.0);
    final sharpness = profile == LightProfile.dark ? 0.0 : 0.8;

    return switch (challenge) {
      ChallengeType.smile => FaceSnapshot(
          faceCount: 1,
          headEulerAngleY: 0,
          leftEyeOpenProb: openEye,
          rightEyeOpenProb: openEye,
          smilingProb: (thresholds.smileMinProb + 0.1).clamp(0.0, 1.0),
          faceSizeRatio: faceSize,
          sharpnessScore: sharpness,
        ),
      ChallengeType.turnHeadLeft => FaceSnapshot(
          faceCount: 1,
          headEulerAngleY: -(thresholds.headTurnMinDegrees + 5),
          leftEyeOpenProb: openEye,
          rightEyeOpenProb: openEye,
          smilingProb: 0.2,
          faceSizeRatio: faceSize,
          sharpnessScore: sharpness,
        ),
      ChallengeType.turnHeadRight => FaceSnapshot(
          faceCount: 1,
          headEulerAngleY: thresholds.headTurnMinDegrees + 5,
          leftEyeOpenProb: openEye,
          rightEyeOpenProb: openEye,
          smilingProb: 0.2,
          faceSizeRatio: faceSize,
          sharpnessScore: sharpness,
        ),
      ChallengeType.winkLeftEye => FaceSnapshot(
          faceCount: 1,
          headEulerAngleY: 0,
          leftEyeOpenProb: closedEye,
          rightEyeOpenProb: openEye,
          smilingProb: 0.2,
          faceSizeRatio: faceSize,
          sharpnessScore: sharpness,
        ),
      ChallengeType.winkRightEye => FaceSnapshot(
          faceCount: 1,
          headEulerAngleY: 0,
          leftEyeOpenProb: openEye,
          rightEyeOpenProb: closedEye,
          smilingProb: 0.2,
          faceSizeRatio: faceSize,
          sharpnessScore: sharpness,
        ),
    };
  }

  group('ChallengeValidator — full matrix (every challenge x every light profile)',
      () {
    for (final challenge in ChallengeType.values) {
      for (final profile in LightProfile.values) {
        test('${challenge.name} passes in ${profile.name} profile', () {
          final snapshot = passingSnapshotFor(challenge, profile);
          final result = validator.validate(
            challenge: challenge,
            snapshot: snapshot,
            lightProfile: profile,
            config: baseConfig,
          );
          expect(result.passed, isTrue, reason: result.reason);
          expect(result.progress, 1.0);
        });
      }
    }
  });

  group('ChallengeValidator — failure rules & edge cases', () {
    test('fails when faceCount is 0 or > 1 even in dark profile', () {
      for (final count in [0, 2, 3]) {
        final result = validator.validate(
          challenge: ChallengeType.smile,
          snapshot: FaceSnapshot(
            faceCount: count,
            smilingProb: 0.99,
            leftEyeOpenProb: 0.99,
            rightEyeOpenProb: 0.99,
            faceSizeRatio: 0.4,
          ),
          lightProfile: LightProfile.dark,
          config: baseConfig,
        );
        expect(result.passed, isFalse);
      }
    });

    test('fails when face is too small; dark profile allows smaller faces', () {
      const snapshot = FaceSnapshot(
        faceCount: 1,
        smilingProb: 0.9,
        leftEyeOpenProb: 0.9,
        rightEyeOpenProb: 0.9,
        faceSizeRatio: 0.16,
        sharpnessScore: 0.9,
      );

      expect(
        validator
            .validate(
              challenge: ChallengeType.smile,
              snapshot: snapshot,
              lightProfile: LightProfile.bright,
              config: baseConfig,
            )
            .passed,
        isFalse,
      );
      expect(
        validator
            .validate(
              challenge: ChallengeType.smile,
              snapshot: snapshot,
              lightProfile: LightProfile.dark,
              config: baseConfig,
            )
            .passed,
        isTrue,
      );
    });

    test('blur/sharpness fails in bright profile but is skipped in dark', () {
      const blurry = FaceSnapshot(
        faceCount: 1,
        smilingProb: 0.9,
        leftEyeOpenProb: 0.9,
        rightEyeOpenProb: 0.9,
        faceSizeRatio: 0.3,
        sharpnessScore: 0.05,
      );

      expect(
        validator
            .validate(
              challenge: ChallengeType.smile,
              snapshot: blurry,
              lightProfile: LightProfile.bright,
              config: baseConfig,
            )
            .passed,
        isFalse,
      );
      expect(
        validator
            .validate(
              challenge: ChallengeType.smile,
              snapshot: blurry,
              lightProfile: LightProfile.dark,
              config: baseConfig,
            )
            .passed,
        isTrue,
      );
    });

    test('smile and head turns require both eyes open', () {
      const eyesClosedSmile = FaceSnapshot(
        faceCount: 1,
        smilingProb: 0.95,
        leftEyeOpenProb: 0.1,
        rightEyeOpenProb: 0.9,
        faceSizeRatio: 0.3,
      );
      expect(
        validator
            .validate(
              challenge: ChallengeType.smile,
              snapshot: eyesClosedSmile,
              lightProfile: LightProfile.bright,
              config: baseConfig,
            )
            .passed,
        isFalse,
      );

      const eyesClosedTurn = FaceSnapshot(
        faceCount: 1,
        headEulerAngleY: -28,
        leftEyeOpenProb: 0.9,
        rightEyeOpenProb: 0.1,
        faceSizeRatio: 0.3,
      );
      expect(
        validator
            .validate(
              challenge: ChallengeType.turnHeadLeft,
              snapshot: eyesClosedTurn,
              lightProfile: LightProfile.bright,
              config: baseConfig,
            )
            .passed,
        isFalse,
      );
    });

    test('head turn fails when turning in the wrong direction', () {
      const turnedRight = FaceSnapshot(
        faceCount: 1,
        headEulerAngleY: 30,
        leftEyeOpenProb: 0.9,
        rightEyeOpenProb: 0.9,
        faceSizeRatio: 0.3,
      );
      final result = validator.validate(
        challenge: ChallengeType.turnHeadLeft,
        snapshot: turnedRight,
        lightProfile: LightProfile.bright,
        config: baseConfig,
      );
      expect(result.passed, isFalse);
      expect(result.reason, contains('left'));
    });

    test('wink fails if both eyes are closed or wrong eye is closed', () {
      const bothClosed = FaceSnapshot(
        faceCount: 1,
        leftEyeOpenProb: 0.1,
        rightEyeOpenProb: 0.1,
        faceSizeRatio: 0.3,
      );
      expect(
        validator
            .validate(
              challenge: ChallengeType.winkLeftEye,
              snapshot: bothClosed,
              lightProfile: LightProfile.dim,
              config: baseConfig,
            )
            .passed,
        isFalse,
      );

      const wrongEye = FaceSnapshot(
        faceCount: 1,
        leftEyeOpenProb: 0.9,
        rightEyeOpenProb: 0.1,
        faceSizeRatio: 0.3,
      );
      expect(
        validator
            .validate(
              challenge: ChallengeType.winkLeftEye,
              snapshot: wrongEye,
              lightProfile: LightProfile.dim,
              config: baseConfig,
            )
            .passed,
        isFalse,
      );
    });

    test('mirrorHeadYaw and swapEyes flags invert raw front-camera readings',
        () {
      const mirroredConfig = ValidationConfig(
        mirrorHeadYaw: true,
        swapEyes: true,
      );

      // Raw yaw +28 becomes -28 when mirrored -> matches turnHeadLeft.
      const rawPositiveYaw = FaceSnapshot(
        faceCount: 1,
        headEulerAngleY: 28,
        leftEyeOpenProb: 0.9,
        rightEyeOpenProb: 0.9,
        faceSizeRatio: 0.3,
      );
      expect(
        validator
            .validate(
              challenge: ChallengeType.turnHeadLeft,
              snapshot: rawPositiveYaw,
              lightProfile: LightProfile.bright,
              config: mirroredConfig,
            )
            .passed,
        isTrue,
      );

      // Raw right eye closed (0.1) & left open (0.9) becomes left closed when swapEyes=true.
      const rawRightClosed = FaceSnapshot(
        faceCount: 1,
        leftEyeOpenProb: 0.9,
        rightEyeOpenProb: 0.1,
        faceSizeRatio: 0.3,
      );
      expect(
        validator
            .validate(
              challenge: ChallengeType.winkLeftEye,
              snapshot: rawRightClosed,
              lightProfile: LightProfile.bright,
              config: mirroredConfig,
            )
            .passed,
        isTrue,
      );
    });

    test('sensitivity presets scale thresholds monotonically', () {
      final easy = ValidationConfig.forSensitivity(ChallengeSensitivity.easy);
      final normal =
          ValidationConfig.forSensitivity(ChallengeSensitivity.normal);
      final strict =
          ValidationConfig.forSensitivity(ChallengeSensitivity.strict);

      expect(easy.bright.smileMinProb, lessThan(normal.bright.smileMinProb));
      expect(normal.bright.smileMinProb, lessThan(strict.bright.smileMinProb));
      expect(
        easy.bright.headTurnMinDegrees,
        lessThan(strict.bright.headTurnMinDegrees),
      );
    });
  });
}
