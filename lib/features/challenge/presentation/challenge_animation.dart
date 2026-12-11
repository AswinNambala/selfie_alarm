import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/challenge_type.dart';

/// Swappable visual contract for the selfie challenge instruction.
abstract class ChallengeVisualWidget extends StatefulWidget {
  const ChallengeVisualWidget({
    super.key,
    required this.challenge,
    this.size = 132,
  });

  final ChallengeType challenge;
  final double size;
}

/// Looping stylized smiling face rendered with CustomPainter + AnimationController.
class ChallengeAnimation extends ChallengeVisualWidget {
  const ChallengeAnimation({
    super.key,
    super.challenge = ChallengeType.smile,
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
      duration: const Duration(milliseconds: 1600),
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
          final wave = 0.5 - 0.5 * math.cos(_controller.value * 2 * math.pi);
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _SmileFacePainter(progress: wave),
          );
        },
      ),
    );
  }
}

class _SmileFacePainter extends CustomPainter {
  const _SmileFacePainter({required this.progress});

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

    // Open eyes.
    final eyeY = center.dy - radius * 0.16;
    final eyeOffsetX = radius * 0.34;
    final eyePaint = Paint()
      ..color = AppColors.textPrimary
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(center.dx - eyeOffsetX, eyeY),
      radius * 0.12,
      eyePaint,
    );
    canvas.drawCircle(
      Offset(center.dx + eyeOffsetX, eyeY),
      radius * 0.12,
      eyePaint,
    );

    // Animated amber smile curve.
    final mouthCenter = Offset(center.dx, center.dy + radius * 0.24);
    final mouthWidth = radius * 0.56;
    final curveDepth = radius * (0.08 + 0.28 * progress);

    final mouthPath = Path()
      ..moveTo(mouthCenter.dx - mouthWidth / 2, mouthCenter.dy)
      ..quadraticBezierTo(
        mouthCenter.dx,
        mouthCenter.dy + curveDepth,
        mouthCenter.dx + mouthWidth / 2,
        mouthCenter.dy,
      );

    final mouthPaint = Paint()
      ..color = AppColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(mouthPath, mouthPaint);
  }

  @override
  bool shouldRepaint(covariant _SmileFacePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
