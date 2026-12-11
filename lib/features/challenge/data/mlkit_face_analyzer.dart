import 'dart:typed_data';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../domain/face_snapshot.dart';
import '../domain/light_profile.dart';

/// Abstraction over on-device face analysis for live frames and captured stills.
abstract class FaceAnalyzer {
  Future<FaceSnapshot> analyzeCameraImage(
    CameraImage image, {
    required int sensorOrientation,
  });

  Future<FaceSnapshot> analyzeStillFile(
    String filePath, {
    required double fallbackLuminance,
  });

  Future<void> dispose();
}

/// On-device Google ML Kit Face Detection implementation.
class MlKitFaceAnalyzer implements FaceAnalyzer {
  MlKitFaceAnalyzer()
      : _detector = FaceDetector(
          options: FaceDetectorOptions(
            enableClassification: true,
            enableLandmarks: false,
            enableContours: false,
            enableTracking: false,
            minFaceSize: 0.14,
            performanceMode: FaceDetectorMode.fast,
          ),
        );

  final FaceDetector _detector;
  bool _disposed = false;

  @override
  Future<FaceSnapshot> analyzeCameraImage(
    CameraImage image, {
    required int sensorOrientation,
  }) async {
    if (_disposed || image.planes.isEmpty) {
      return const FaceSnapshot(faceCount: 0);
    }

    final yBytes = image.planes.first.bytes;
    final luminance = LuminanceAnalyzer.averageLuminance(yBytes);
    final inputImage = _cameraImageToInputImage(image, sensorOrientation);
    if (inputImage == null) {
      return FaceSnapshot(faceCount: 0, luminance: luminance);
    }

    final faces = await _detector.processImage(inputImage);
    final frameWidth = (sensorOrientation == 90 || sensorOrientation == 270)
        ? image.height.toDouble()
        : image.width.toDouble();
    return _facesToSnapshot(
      faces,
      frameWidth: frameWidth,
      luminance: luminance,
    );
  }

  @override
  Future<FaceSnapshot> analyzeStillFile(
    String filePath, {
    required double fallbackLuminance,
  }) async {
    if (_disposed) {
      return FaceSnapshot(faceCount: 0, luminance: fallbackLuminance);
    }
    final inputImage = InputImage.fromFilePath(filePath);
    final faces = await _detector.processImage(inputImage);
    // Still capture from front camera is typically 720–1080px wide; use
    // bounding box width heuristic when exact decoded width isn't passed.
    final estimatedWidth = faces.isNotEmpty
        ? (faces.first.boundingBox.right * 1.4).clamp(480.0, 2400.0)
        : 720.0;
    return _facesToSnapshot(
      faces,
      frameWidth: estimatedWidth,
      luminance: fallbackLuminance,
    );
  }

  FaceSnapshot _facesToSnapshot(
    List<Face> faces, {
    required double frameWidth,
    required double luminance,
  }) {
    if (faces.isEmpty) {
      return FaceSnapshot(faceCount: 0, luminance: luminance);
    }
    if (faces.length > 1) {
      return FaceSnapshot(faceCount: faces.length, luminance: luminance);
    }
    final face = faces.first;
    final ratio = frameWidth > 0
        ? (face.boundingBox.width / frameWidth).clamp(0.0, 1.0)
        : 0.25;
    return FaceSnapshot(
      faceCount: 1,
      headEulerAngleY: face.headEulerAngleY,
      leftEyeOpenProb: face.leftEyeOpenProbability,
      rightEyeOpenProb: face.rightEyeOpenProbability,
      smilingProb: face.smilingProbability,
      faceSizeRatio: ratio,
      luminance: luminance,
      sharpnessScore: 1.0,
    );
  }

  InputImage? _cameraImageToInputImage(
    CameraImage image,
    int sensorOrientation,
  ) {
    final rotation = InputImageRotationValue.fromRawValue(sensorOrientation) ??
        InputImageRotation.rotation270deg;
    final rawFormat = image.format.raw;
    final format = rawFormat is int
        ? InputImageFormatValue.fromRawValue(rawFormat)
        : null;

    if (format == InputImageFormat.nv21 && image.planes.length == 1) {
      return InputImage.fromBytes(
        bytes: image.planes.first.bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
    }

    // Convert YUV_420_888 to NV21 for Android ML Kit compatibility.
    if (image.planes.length >= 3) {
      final nv21 = _yuv420ToNv21(image);
      return InputImage.fromBytes(
        bytes: nv21,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: image.width,
        ),
      );
    }

    return null;
  }

  Uint8List _yuv420ToNv21(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final out = Uint8List(width * height * 3 ~/ 2);
    var offset = 0;

    // Copy Y plane row by row.
    for (var row = 0; row < height; row++) {
      final rowStart = row * yPlane.bytesPerRow;
      out.setRange(offset, offset + width, yPlane.bytes, rowStart);
      offset += width;
    }

    // Interleave V and U for NV21.
    final uvHeight = height ~/ 2;
    final uvWidth = width ~/ 2;
    final uvPixelStride = uPlane.bytesPerPixel ?? 1;
    for (var row = 0; row < uvHeight; row++) {
      final uRowStart = row * uPlane.bytesPerRow;
      final vRowStart = row * vPlane.bytesPerRow;
      for (var col = 0; col < uvWidth; col++) {
        final vIndex = vRowStart + col * (vPlane.bytesPerPixel ?? uvPixelStride);
        final uIndex = uRowStart + col * uvPixelStride;
        out[offset++] = vPlane.bytes[vIndex];
        out[offset++] = uPlane.bytes[uIndex];
      }
    }
    return out;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _detector.close();
  }
}
