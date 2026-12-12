import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';

/// Stitch-styled Success confirmation screen ("You're up!" + "Photo deleted"),
/// responsive across narrow phones, landscape, and tablets.
class RingSuccessScreen extends StatefulWidget {
  const RingSuccessScreen({
    super.key,
    this.isEmergency = false,
  });

  final bool isEmergency;

  @override
  State<RingSuccessScreen> createState() => _RingSuccessScreenState();
}

class _RingSuccessScreenState extends State<RingSuccessScreen> {
  Timer? _autoCloseTimer;

  @override
  void initState() {
    super.initState();
    _autoCloseTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) context.go('/');
    });
  }

  @override
  void dispose() {
    _autoCloseTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = widget.isEmergency ? AppColors.error : AppColors.accent;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 480,
                  minHeight: (constraints.maxHeight - AppSpacing.xl * 2)
                      .clamp(0.0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            widget.isEmergency ? 'Stopped' : 'Challenge',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.headlineLarge?.copyWith(
                              fontSize: 32,
                              color: accent,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusPill),
                          ),
                          child: Text(
                            widget.isEmergency ? 'Emergency Off' : 'Verified',
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.onAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      width: 212,
                      height: 264,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(106),
                        border: Border.all(color: accent, width: 5),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: accent.withValues(alpha: 0.45),
                                  blurRadius: 32,
                                ),
                              ],
                            ),
                            child: Icon(
                              widget.isEmergency
                                  ? Icons.warning_amber_rounded
                                  : Icons.check_rounded,
                              size: 42,
                              color: AppColors.onAccent,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            widget.isEmergency ? 'Alarm stopped' : "You're up!",
                            style:
                                textTheme.headlineSmall?.copyWith(fontSize: 22),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Photo deleted',
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!widget.isEmergency) ...[
                          const Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            alignment: WrapAlignment.center,
                            children: [
                              _VerifiedPill(label: 'Eyes open'),
                              _VerifiedPill(label: 'Pose verified'),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        AppButton(
                          label: 'Done',
                          onPressed: () => context.go('/'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VerifiedPill extends StatelessWidget {
  const _VerifiedPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.accent),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            size: 16,
            color: AppColors.accent,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
          ),
        ],
      ),
    );
  }
}
