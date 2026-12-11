import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Day-of-week selectable chip with 48dp minimum touch target (adapts cleanly
/// inside narrow 7-day rows without overflowing).
class AppDayChip extends StatelessWidget {
  const AppDayChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final targetWidth = maxW.isFinite
            ? math.min(maxW, AppSpacing.minTouchTarget)
            : AppSpacing.minTouchTarget;
        final circleSize = math.min(40.0, math.max(32.0, targetWidth - 4.0));

        return Semantics(
          button: true,
          selected: selected,
          label: semanticLabel ?? label,
          child: InkResponse(
            onTap: onTap,
            radius: targetWidth / 2,
            child: SizedBox(
              width: targetWidth,
              height: AppSpacing.minTouchTarget,
              child: Center(
                child: AnimatedContainer(
                  duration: AppSpacing.fastDuration,
                  curve: Curves.easeOutCubic,
                  width: circleSize,
                  height: circleSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.accent
                        : AppColors.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          selected ? AppColors.accent : AppColors.borderSubtle,
                    ),
                  ),
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: selected
                              ? AppColors.onAccent
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
