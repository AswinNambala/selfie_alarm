import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';

/// Brief confirmation screen displayed after an alarm is successfully dismissed.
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
    final accent = widget.isEmergency ? AppColors.error : AppColors.success;
    final bg =
        widget.isEmergency ? AppColors.errorSubtle : AppColors.successSubtle;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: bg,
                  shape: BoxShape.circle,
                  border: Border.all(color: accent, width: 2),
                ),
                child: Icon(
                  widget.isEmergency
                      ? Icons.warning_amber_rounded
                      : Icons.check_rounded,
                  size: 48,
                  color: accent,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                widget.isEmergency ? 'Emergency Off used' : 'Good morning!',
                style: textTheme.headlineLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                widget.isEmergency
                    ? 'Alarm stopped and logged. Photo cache cleared.'
                    : 'Alarm turned off and your selfie was deleted immediately.',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const Spacer(),
              AppButton(
                label: 'Done',
                onPressed: () => context.go('/'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
