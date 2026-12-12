import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/photo_cache_cleaner.dart';
import '../../ringing/presentation/ringing_providers.dart';
import '../data/mlkit_face_analyzer.dart';
import '../data/screen_brightness_controller.dart';
import 'challenge_animation.dart';
import 'challenge_providers.dart';
import 'challenge_view_model.dart';

/// Full-screen live front-camera selfie challenge with rounded mask, fill light,
/// progress ring, attempt dots, and hidden debug calibration overlay.
class ChallengeScreen extends ConsumerStatefulWidget {
  const ChallengeScreen({super.key});

  @override
  ConsumerState<ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends ConsumerState<ChallengeScreen> {
  CameraController? _cameraController;
  MlKitFaceAnalyzer? _faceAnalyzer;
  late final FillLightBrightnessController _brightnessController;
  late final PhotoCacheStore _photoCacheStore;

  Timer? _countdownTimer;
  DateTime _lastFrameAnalyzedAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _analyzingFrame = false;
  bool _cameraReady = false;
  bool _disposed = false;
  int _sensorOrientation = 270;
  String? _cameraError;

  static const Duration _frameThrottle = Duration(milliseconds: 85); // ~12 fps

  @override
  void initState() {
    super.initState();
    _brightnessController = ref.read(fillLightBrightnessControllerProvider);
    _photoCacheStore = ref.read(photoCacheStoreProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final challenge = ref.read(ringingViewModelProvider).challenge;
      ref.read(challengeViewModelProvider.notifier).startAttempt(challenge);
      _startCountdownTimer();
      unawaited(_initCamera());
    });
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _disposed) return;
      final vm = ref.read(challengeViewModelProvider.notifier);
      vm.tickCountdown();
      final outcome = ref.read(challengeViewModelProvider).outcome;
      if (outcome == ChallengeAttemptOutcome.failed) {
        unawaited(_teardownAndPopFailed());
      }
    });
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (_disposed) return;
      final front = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      _sensorOrientation = front.sensorOrientation;

      final controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await controller.initialize();
      if (_disposed) {
        await controller.dispose();
        return;
      }

      _cameraController = controller;
      _faceAnalyzer = MlKitFaceAnalyzer();
      await controller.startImageStream(_onCameraImage);

      if (mounted) {
        setState(() => _cameraReady = true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cameraError = 'Camera unavailable: $e');
      }
    }
  }

  void _onCameraImage(CameraImage image) {
    if (_disposed || _analyzingFrame) return;
    final now = DateTime.now();
    if (now.difference(_lastFrameAnalyzedAt) < _frameThrottle) return;
    _lastFrameAnalyzedAt = now;
    _analyzingFrame = true;

    unawaited(_analyzeLiveFrame(image));
  }

  Future<void> _analyzeLiveFrame(CameraImage image) async {
    try {
      final analyzer = _faceAnalyzer;
      if (analyzer == null || _disposed) return;

      final snapshot = await analyzer.analyzeCameraImage(
        image,
        sensorOrientation: _sensorOrientation,
      );
      if (_disposed || !mounted) return;

      final vm = ref.read(challengeViewModelProvider.notifier);
      final shouldCaptureStill = vm.processLiveSnapshot(snapshot);

      final fillLight = ref.read(challengeViewModelProvider).fillLightActive;
      if (fillLight) {
        await _brightnessController.setMaxBrightness();
      }

      if (shouldCaptureStill) {
        await _captureAndValidateStill(snapshot.luminance);
      }
    } catch (_) {
      // Ignore transient frame errors; next frame will retry.
    } finally {
      _analyzingFrame = false;
    }
  }

  Future<void> _captureAndValidateStill(double fallbackLuminance) async {
    final controller = _cameraController;
    final analyzer = _faceAnalyzer;
    if (controller == null || analyzer == null || _disposed) return;

    String? cachedFilePath;
    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }

      final xfile = await controller.takePicture();
      final cacheDir = await _photoCacheStore.getChallengeCacheDir();
      final targetPath =
          '${cacheDir.path}${Platform.pathSeparator}attempt_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(xfile.path).copy(targetPath);
      await _photoCacheStore.deleteFile(xfile.path);
      cachedFilePath = targetPath;

      final stillSnapshot = await analyzer.analyzeStillFile(
        targetPath,
        fallbackLuminance: fallbackLuminance,
      );
      if (_disposed || !mounted) {
        await _photoCacheStore.deleteFile(cachedFilePath);
        return;
      }

      final passed = await ref
          .read(challengeViewModelProvider.notifier)
          .evaluateCapturedStill(
            stillSnapshot: stillSnapshot,
            capturedPhotoPath: cachedFilePath,
          );

      await _disposeCameraAndMlKit();
      if (!mounted) return;

      if (passed) {
        unawaited(HapticFeedback.heavyImpact());
        context.go('/ring/success');
      } else {
        unawaited(HapticFeedback.vibrate());
        context.pop();
      }
    } catch (_) {
      await _photoCacheStore.deleteFile(cachedFilePath);
      if (!_disposed && mounted) {
        ref
            .read(ringingViewModelProvider.notifier)
            .recordFailedAttempt('Capture failed');
        await _teardownAndPopFailed();
      }
    }
  }

  Future<void> _teardownAndPopFailed() async {
    await _disposeCameraAndMlKit();
    if (mounted) {
      context.pop();
    }
  }

  Future<void> _disposeCameraAndMlKit() async {
    _countdownTimer?.cancel();
    _countdownTimer = null;

    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) {
      try {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
      } catch (_) {}
      try {
        await controller.dispose();
      } catch (_) {}
    }

    final analyzer = _faceAnalyzer;
    _faceAnalyzer = null;
    if (analyzer != null) {
      await analyzer.dispose();
    }

    await _brightnessController.restoreBrightness();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_disposeCameraAndMlKit());
    unawaited(_photoCacheStore.clearAll());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final challengeState = ref.watch(challengeViewModelProvider);
    final ringingState = ref.watch(ringingViewModelProvider);
    final textTheme = Theme.of(context).textTheme;

    final fillLight = challengeState.fillLightActive;
    final progressValue = challengeState.holdProgress > 0
        ? challengeState.holdProgress
        : (challengeState.liveResult?.progress ?? 0.0) * 0.35;

    // Light-theme surface & text colors when dark-room fill light is latched ON,
    // turning the whole screen into a steady, bright softbox for better face lighting.
    const lightCanvas = Color(0xFFFFFAF0);
    const lightCardBg = Color(0xF5FFFFFF);
    const lightPrimaryText = Color(0xFF121212);
    const lightSecondaryText = Color(0xFF525258);
    const lightAccent = Color(0xFFD98200);
    const lightBorder = Color(0xFFE5DEC9);

    final cardBg =
        fillLight ? lightCardBg : AppColors.background.withValues(alpha: 0.78);
    final pillBg =
        fillLight ? lightCardBg : AppColors.surface.withValues(alpha: 0.95);
    final primaryText = fillLight ? lightPrimaryText : AppColors.textPrimary;
    final secondaryText =
        fillLight ? lightSecondaryText : AppColors.textSecondary;
    final accentColor = fillLight ? lightAccent : AppColors.accent;
    final borderColor = fillLight ? lightBorder : AppColors.borderSubtle;

    return Scaffold(
      backgroundColor: fillLight ? lightCanvas : AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(fillLight ? AppSpacing.xl : AppSpacing.md),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 4),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Live camera preview or loading/error state.
                if (_cameraError != null)
                  Container(
                    color: fillLight ? lightCanvas : AppColors.surface,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      _cameraError!,
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.error),
                      textAlign: TextAlign.center,
                    ),
                  )
                else if (_cameraReady && _cameraController != null)
                  FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: _cameraController!.value.previewSize?.height ?? 720,
                      height:
                          _cameraController!.value.previewSize?.width ?? 1280,
                      child: CameraPreview(_cameraController!),
                    ),
                  )
                else
                  Container(
                    color: fillLight ? lightCanvas : AppColors.surface,
                    alignment: Alignment.center,
                    child: CircularProgressIndicator(
                      color: accentColor,
                    ),
                  ),

                // Subtle top & bottom gradient scrims only in dark theme; omit in
                // light fill-light mode so the screen emits maximum steady light.
                if (!fillLight)
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.65),
                            Colors.transparent,
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.72),
                          ],
                          stops: const [0.0, 0.28, 0.72, 1.0],
                        ),
                      ),
                    ),
                  ),

                // Responsive oval face frame progress ring (adapts to phones, landscape, and tablets).
                IgnorePointer(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final ovalW =
                          (constraints.maxWidth * 0.62).clamp(150.0, 260.0);
                      final ovalH =
                          (constraints.maxHeight * 0.44).clamp(160.0, 320.0);
                      return Center(
                        child: CustomPaint(
                          size: Size(ovalW, ovalH),
                          painter: _OvalProgressPainter(
                            progress: progressValue.clamp(0.0, 1.0),
                            activeColor: challengeState.holdProgress > 0
                                ? accentColor
                                : accentColor.withValues(alpha: 0.75),
                            trackColor: fillLight
                                ? Colors.white.withValues(alpha: 0.85)
                                : AppColors.borderSubtle,
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Top instruction banner (centered at maxWidth 520 on tablets).
                Positioned(
                  top: AppSpacing.md,
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            ChallengeAnimation(
                              challenge: challengeState.challenge,
                              size: 52,
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    challengeState.challenge.shortCue,
                                    style: textTheme.headlineSmall?.copyWith(
                                      color: accentColor,
                                    ),
                                  ),
                                  Text(
                                    challengeState.liveResult?.reason ??
                                        'Hold steady for a moment',
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: primaryText,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Bottom status pill bar (centered at maxWidth 520 on tablets; safe on 320dp phones).
                Positioned(
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  bottom: AppSpacing.md,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: pillBg,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Attempts',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: secondaryText,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  _AttemptDots(
                                    failedAttempts: ringingState.failedAttempts,
                                    isLightMode: fillLight,
                                  ),
                                  if (fillLight) ...[
                                    const SizedBox(width: AppSpacing.xs),
                                    Icon(
                                      Icons.wb_sunny_rounded,
                                      size: 16,
                                      color: accentColor,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        'Light mode',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.labelMedium?.copyWith(
                                          color: accentColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            _CountdownBadge(
                              seconds: challengeState.remainingSeconds,
                              isLightMode: fillLight,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountdownBadge extends StatelessWidget {
  const _CountdownBadge({
    required this.seconds,
    this.isLightMode = false,
  });

  final int seconds;
  final bool isLightMode;

  @override
  Widget build(BuildContext context) {
    final urgent = seconds <= 5;
    final color = urgent
        ? AppColors.error
        : (isLightMode ? const Color(0xFFD98200) : AppColors.accent);
    final textColor = urgent
        ? AppColors.error
        : (isLightMode ? const Color(0xFF121212) : AppColors.textPrimary);
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: (seconds / 20.0).clamp(0.0, 1.0),
            strokeWidth: 3,
            backgroundColor:
                isLightMode ? const Color(0xFFE5DEC9) : AppColors.borderSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
          Text(
            '${seconds}s',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}

class _OvalProgressPainter extends CustomPainter {
  const _OvalProgressPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(3),
      Radius.circular(size.width / 2),
    );

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    canvas.drawRRect(rrect, trackPaint);

    if (progress <= 0) return;

    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final extract = metric.extractPath(0, metric.length * progress);

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(extract, activePaint);
  }

  @override
  bool shouldRepaint(covariant _OvalProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor;
  }
}

class _AttemptDots extends StatelessWidget {
  const _AttemptDots({
    required this.failedAttempts,
    this.isLightMode = false,
  });

  final int failedAttempts;
  final bool isLightMode;

  @override
  Widget build(BuildContext context) {
    final idleBorder =
        isLightMode ? const Color(0xFF525258) : AppColors.textPrimary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(2, (index) {
        final failed = index < failedAttempts;
        return Container(
          width: 12,
          height: 12,
          margin: const EdgeInsets.only(right: AppSpacing.xs),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: failed
                ? AppColors.error
                : idleBorder.withValues(alpha: 0.25),
            border: Border.all(
              color: failed ? AppColors.error : idleBorder,
            ),
          ),
        );
      }),
    );
  }
}
