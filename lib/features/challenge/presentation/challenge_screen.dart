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
      } else {
        await _brightnessController.restoreBrightness();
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
    final vm = ref.read(challengeViewModelProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    final fillLight = challengeState.fillLightActive;
    final progressValue = challengeState.holdProgress > 0
        ? challengeState.holdProgress
        : (challengeState.liveResult?.progress ?? 0.0) * 0.35;

    return Scaffold(
      backgroundColor:
          fillLight ? AppColors.warmFillLight : AppColors.background,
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
                    color: AppColors.surface,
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
                    color: AppColors.surface,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(
                      color: AppColors.accent,
                    ),
                  ),

                // Subtle top & bottom gradient scrims for legibility.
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

                // Live progress ring around the center face target area.
                IgnorePointer(
                  child: Center(
                    child: SizedBox(
                      width: 248,
                      height: 248,
                      child: CircularProgressIndicator(
                        value: progressValue.clamp(0.0, 1.0),
                        strokeWidth: 7,
                        backgroundColor:
                            AppColors.textPrimary.withValues(alpha: 0.18),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          challengeState.holdProgress > 0
                              ? AppColors.accent
                              : AppColors.textPrimary.withValues(alpha: 0.55),
                        ),
                      ),
                    ),
                  ),
                ),

                // Top instruction bar (long-press to toggle calibration debug overlay).
                Positioned(
                  top: AppSpacing.md,
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  child: GestureDetector(
                    onLongPress: vm.toggleDebugOverlay,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background.withValues(alpha: 0.78),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          ChallengeAnimation(
                            challenge: challengeState.challenge,
                            size: 56,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  challengeState.challenge.shortCue,
                                  style: textTheme.headlineSmall?.copyWith(
                                    color: AppColors.accent,
                                  ),
                                ),
                                Text(
                                  challengeState.liveResult?.reason ??
                                      'Hold steady for a moment',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          _CountdownBadge(
                            seconds: challengeState.remainingSeconds,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Hidden debug calibration overlay for physical-device tuning.
                if (challengeState.debugOverlayVisible)
                  Positioned(
                    top: 112,
                    left: AppSpacing.md,
                    right: AppSpacing.md,
                    child: _DebugCalibrationOverlay(
                      state: challengeState,
                      onToggleMirrorYaw: vm.toggleMirrorHeadYaw,
                      onToggleSwapEyes: vm.toggleSwapEyes,
                    ),
                  ),

                // Bottom attempt dots and fill-light indicator.
                Positioned(
                  left: AppSpacing.lg,
                  right: AppSpacing.lg,
                  bottom: AppSpacing.lg,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _AttemptDots(failedAttempts: ringingState.failedAttempts),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xxs + 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.background.withValues(alpha: 0.75),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              fillLight
                                  ? Icons.wb_sunny_rounded
                                  : Icons.lock_outline_rounded,
                              size: 14,
                              color: fillLight
                                  ? AppColors.accent
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              fillLight ? 'Fill light on' : 'On-device only',
                              style: textTheme.labelMedium?.copyWith(
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
  const _CountdownBadge({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    final urgent = seconds <= 5;
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: urgent ? AppColors.errorSubtle : AppColors.surfaceElevated,
        shape: BoxShape.circle,
        border: Border.all(
          color: urgent ? AppColors.error : AppColors.borderSubtle,
        ),
      ),
      child: Text(
        '${seconds}s',
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: urgent ? AppColors.error : AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _AttemptDots extends StatelessWidget {
  const _AttemptDots({required this.failedAttempts});

  final int failedAttempts;

  @override
  Widget build(BuildContext context) {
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
                : AppColors.textPrimary.withValues(alpha: 0.3),
            border: Border.all(
              color: failed ? AppColors.error : AppColors.textPrimary,
            ),
          ),
        );
      }),
    );
  }
}

class _DebugCalibrationOverlay extends StatelessWidget {
  const _DebugCalibrationOverlay({
    required this.state,
    required this.onToggleMirrorYaw,
    required this.onToggleSwapEyes,
  });

  final ChallengeState state;
  final VoidCallback onToggleMirrorYaw;
  final VoidCallback onToggleSwapEyes;

  @override
  Widget build(BuildContext context) {
    final s = state.liveSnapshot;
    String fmt(double? v) => v == null ? '--' : v.toStringAsFixed(2);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'CALIBRATION · ${state.lightProfile.name.toUpperCase()} · lum ${s?.luminance.toStringAsFixed(0) ?? '--'}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.accent,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'faces: ${s?.faceCount ?? 0} | yaw: ${fmt(s?.headEulerAngleY)}° | smile: ${fmt(s?.smilingProb)} | L: ${fmt(s?.leftEyeOpenProb)} | R: ${fmt(s?.rightEyeOpenProb)}',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              ActionChip(
                label: Text('mirrorYaw: ${state.config.mirrorHeadYaw}'),
                onPressed: onToggleMirrorYaw,
              ),
              const SizedBox(width: AppSpacing.xs),
              ActionChip(
                label: Text('swapEyes: ${state.config.swapEyes}'),
                onPressed: onToggleSwapEyes,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
