import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/challenge_type.dart';

/// Swappable visual contract for challenge instructions.
/// Replace the backing painter with a Rive/Lottie asset later without touching ViewModels.
abstract class ChallengeVisualWidget extends StatefulWidget {
  const ChallengeVisualWidget({
    super.key,
    required this.challenge,
    this.size = 132,
  });

  final ChallengeType challenge;
  final double size;
}

/// Looping stylized face animation rendered with CustomPainter + AnimationController.
class ChallengeAnimation extends ChallengeVisualWidget {
  const ChallengeAnimation({
    super.key,
    required super.challenge,
    super.size = 132,
  });

  @override
  State<ChallengeAnimation> createState() => _ChallengeAnimationState();
}

class _ChallengeAnimationState extends State<ChallengeAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          // Smooth 0 -> 1 -> 0 breathing wave.
          final wave =
              0.5 - 0.5 * math.cos(_controller.value * 2 * math.pi);

          final isTurnLeft = widget.challenge == ChallengeType.turnHeadLeft;
          final isTurnRight = widget.challenge == ChallengeType.turnHeadRight;
          final yawAngle = isTurnLeft
              ? -0.45 * wave
              : isTurnRight
                  ? 0.45 * wave
                  : 0.0;

          final transform = Matrix4.identity()
            ..setEntry(3, 2, 0.0025)
            ..rotateY(yawAngle);

          return Stack(
            alignment: Alignment.center,
            children: [
              Transform(
                alignment: Alignment.center,
                transform: transform,
                child: CustomPaint(
                  size: Size.square(widget.size),
                  painter: _StylizedFacePainter(
                    challenge: widget.challenge,
                    progress: wave,
                  ),
                ),
              ),
              if (isTurnLeft || isTurnRight)
                Positioned(
                  left: isTurnLeft ? 2 : null,
                  right: isTurnRight ? 2 : null,
                  child: Opacity(
                    opacity: 0.45 + 0.55 * wave,
                    child: Icon(
                      isTurnLeft
                          ? Icons.arrow_back_rounded
                          : Icons.arrow_forward_rounded,
                      color: AppColors.accent,
                      size: widget.size * 0.22,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _StylizedFacePainter extends CustomPainter {
  const _StylizedFacePainter({
    required this.challenge,
    required this.progress,
  });

  final ChallengeType challenge;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.38;

    // Subtle studio glow behind face.
    final glowPaint = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.12 + 0.06 * progress)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 1.15, glowPaint);

    // Head outline.
    final headPaint = Paint()
      ..color = AppColors.surfaceElevated
      ..style = PaintingStyle.fill;
    final headBorder = Paint()
      ..color = AppColors.textPrimary.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    canvas.drawCircle(center, radius, headPaint);
    canvas.drawCircle(center, radius, headBorder);

    // Subtle horizontal shift of facial features during head turn for 3D depth.
    final shiftX = switch (challenge) {
      ChallengeType.turnHeadLeft => -radius * 0.22 * progress,
      ChallengeType.turnHeadRight => radius * 0.22 * progress,
      _ => 0.0,
    };

    final eyeY = center.dy - radius * 0.16;
    final eyeOffsetX = radius * 0.34;
    final leftEyeCenter = Offset(center.dx - eyeOffsetX + shiftX, eyeY);
    final rightEyeCenter = Offset(center.dx + eyeOffsetX + shiftX, eyeY);

    final leftClose =
        challenge == ChallengeType.winkLeftEye ? progress : 0.0;
    final rightClose =
        challenge == ChallengeType.winkRightEye ? progress : 0.0;

    _drawEye(
      canvas,
      leftEyeCenter,
      radius * 0.12,
      closeAmount: leftClose,
      highlight: challenge == ChallengeType.winkLeftEye,
    );
    _drawEye(
      canvas,
      rightEyeCenter,
      radius * 0.12,
      closeAmount: rightClose,
      highlight: challenge == ChallengeType.winkRightEye,
    );

    // Mouth / smile curve.
    final mouthCenter = Offset(center.dx + shiftX, center.dy + radius * 0.26);
    final mouthWidth = radius * 0.56;
    final isSmile = challenge == ChallengeType.smile;
    final curveDepth = isSmile
        ? radius * (0.06 + 0.28 * progress)
        : radius * 0.08;

    final mouthPath = Path()
      ..moveTo(mouthCenter.dx - mouthWidth / 2, mouthCenter.dy)
      ..quadraticBezierTo(
        mouthCenter.dx,
        mouthCenter.dy + curveDepth,
        mouthCenter.dx + mouthWidth / 2,
        mouthCenter.dy,
      );

    final mouthPaint = Paint()
      ..color = isSmile ? AppColors.accent : AppColors.textSecondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = isSmile ? 3.4 : 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(mouthPath, mouthPaint);
  }

  void _drawEye(
    Canvas canvas,
    Offset center,
    double eyeRadius, {
    required double closeAmount,
    required bool highlight,
  }) {
    if (highlight) {
      final ringPaint = Paint()
        ..color = AppColors.accent.withValues(alpha: 0.25 + 0.45 * closeAmount)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, eyeRadius * 1.9, ringPaint);
    }

    if (closeAmount > 0.55) {
      final winkPaint = Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;
      final path = Path()
        ..moveTo(center.dx - eyeRadius * 1.2, center.dy)
        ..quadraticBezierTo(
          center.dx,
          center.dy + eyeRadius * 0.9 * closeAmount,
          center.dx + eyeRadius * 1.2,
          center.dy,
        );
      canvas.drawPath(path, winkPaint);
    } else {
      final scaleY = (1.0 - closeAmount * 0.85).clamp(0.15, 1.0);
      final eyePaint = Paint()
        ..color = AppColors.textPrimary
        ..style = PaintingStyle.fill;
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: eyeRadius * 2,
          height: eyeRadius * 2 * scaleY,
        ),
        eyePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StylizedFacePainter oldDelegate) {
    return oldDelegate.challenge != challenge ||
        oldDelegate.progress != progress;
  }
}
