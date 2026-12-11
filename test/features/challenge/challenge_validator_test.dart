import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/features/challenge/domain/challenge_type.dart';
import 'package:selfie_alarm/features/challenge/domain/challenge_validator.dart';
import 'package:selfie_alarm/features/challenge/domain/face_snapshot.dart';
import 'package:selfie_alarm/features/challenge/domain/light_profile.dart';
import 'package:selfie_alarm/features/challenge/domain/validation_config.dart';

void main() {
  const validator = ChallengeValidator();
  const config = ValidationConfig();

  group('ChallengeValidator — easy smile across all light profiles', () {
    for (final profile in LightProfile.values) {
      test('natural smile passes in ${profile.name} profile', () {
        final thresholds = config.thresholdsFor(profile);
        final snapshot = FaceSnapshot(
          faceCount: 1,
          leftEyeOpenProb: thresholds.eyeOpenMinProb + 0.1,
          rightEyeOpenProb: thresholds.eyeOpenMinProb + 0.1,
          smilingProb: thresholds.smileMinProb + 0.05,
          faceSizeRatio: thresholds.minFaceSizeRatio + 0.05,
        );
        final result = validator.validate(
          challenge: ChallengeType.smile,
          snapshot: snapshot,
          lightProfile: profile,
          config: config,
        );
        expect(result.passed, isTrue, reason: result.reason);
        expect(result.progress, 1.0);
      });
    }
  });

  group('ChallengeValidator — failure rules', () {
    test('fails when faceCount is 0 or > 1 even in dark profile', () {
      for (final count in [0, 2, 3]) {
        final result = validator.validate(
          snapshot: FaceSnapshot(
            faceCount: count,
            smilingProb: 0.99,
            leftEyeOpenProb: 0.99,
            rightEyeOpenProb: 0.99,
            faceSizeRatio: 0.4,
          ),
          lightProfile: LightProfile.dark,
        );
        expect(result.passed, isFalse);
      }
    });

    test('fails when face is too small; dark profile allows smaller faces', () {
      const snapshot = FaceSnapshot(
        faceCount: 1,
        smilingProb: 0.4,
        leftEyeOpenProb: 0.8,
        rightEyeOpenProb: 0.8,
        faceSizeRatio: 0.13,
      );

      expect(
        validator
            .validate(
              snapshot: snapshot,
              lightProfile: LightProfile.bright,
            )
            .passed,
        isFalse,
      );
      expect(
        validator
            .validate(
              snapshot: snapshot,
              lightProfile: LightProfile.dark,
            )
            .passed,
        isTrue,
      );
    });

    test('requires both eyes open', () {
      const eyesClosed = FaceSnapshot(
        faceCount: 1,
        smilingProb: 0.8,
        leftEyeOpenProb: 0.1,
        rightEyeOpenProb: 0.9,
        faceSizeRatio: 0.3,
      );
      expect(
        validator
            .validate(
              snapshot: eyesClosed,
              lightProfile: LightProfile.bright,
            )
            .passed,
        isFalse,
      );
    });

    test('accepts a light/medium smile (0.35) in bright light', () {
      const lightSmile = FaceSnapshot(
        faceCount: 1,
        smilingProb: 0.35,
        leftEyeOpenProb: 0.7,
        rightEyeOpenProb: 0.7,
        faceSizeRatio: 0.25,
      );
      expect(
        validator
            .validate(
              snapshot: lightSmile,
              lightProfile: LightProfile.bright,
            )
            .passed,
        isTrue,
      );
    });
  });
}
