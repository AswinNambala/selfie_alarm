import 'package:flutter/foundation.dart';

/// Pure Dart snapshot of face detection metrics for a single frame or still photo.
@immutable
class FaceSnapshot {
  const FaceSnapshot({
    required this.faceCount,
    this.headEulerAngleY,
    this.leftEyeOpenProb,
    this.rightEyeOpenProb,
    this.smilingProb,
    this.faceSizeRatio = 0.0,
    this.luminance = 128.0,
    this.sharpnessScore = 1.0,
  });

  final int faceCount;

  /// Raw head yaw angle in degrees from ML Kit (positive/negative depends on mirroring).
  final double? headEulerAngleY;

  /// Raw probability (0.0..1.0) that the subject's left eye is open.
  final double? leftEyeOpenProb;

  /// Raw probability (0.0..1.0) that the subject's right eye is open.
  final double? rightEyeOpenProb;

  /// Probability (0.0..1.0) that the subject is smiling.
  final double? smilingProb;

  /// Ratio of face bounding-box width to frame width (0.0..1.0).
  final double faceSizeRatio;

  /// Estimated average Y-plane luminance (0.0..255.0).
  final double luminance;

  /// Optional frame sharpness score (0.0..1.0); skipped in [LightProfile.dark].
  final double sharpnessScore;

  FaceSnapshot copyWith({
    int? faceCount,
    double? headEulerAngleY,
    double? leftEyeOpenProb,
    double? rightEyeOpenProb,
    double? smilingProb,
    double? faceSizeRatio,
    double? luminance,
    double? sharpnessScore,
  }) {
    return FaceSnapshot(
      faceCount: faceCount ?? this.faceCount,
      headEulerAngleY: headEulerAngleY ?? this.headEulerAngleY,
      leftEyeOpenProb: leftEyeOpenProb ?? this.leftEyeOpenProb,
      rightEyeOpenProb: rightEyeOpenProb ?? this.rightEyeOpenProb,
      smilingProb: smilingProb ?? this.smilingProb,
      faceSizeRatio: faceSizeRatio ?? this.faceSizeRatio,
      luminance: luminance ?? this.luminance,
      sharpnessScore: sharpnessScore ?? this.sharpnessScore,
    );
  }
}
