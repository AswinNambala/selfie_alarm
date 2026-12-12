import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/photo_cache_cleaner.dart';
import '../../../core/widgets/app_button.dart';
import '../../challenge/domain/challenge_type.dart';
import '../../challenge/presentation/challenge_animation.dart';
import 'hold_to_confirm_button.dart';
import 'ringing_providers.dart';
import 'ringing_view_model.dart';

/// Lock-screen Active Ringing & Emergency Off UI matching the Stitch design system.
class RingingScreen extends ConsumerStatefulWidget {
  const RingingScreen({
    super.key,
    this.challengePreviewBuilder,
    this.autoInitialize = true,
  });

  final Widget Function(ChallengeType challenge)? challengePreviewBuilder;
  final bool autoInitialize;

  @override
  ConsumerState<RingingScreen> createState() => _RingingScreenState();
}

class _RingingScreenState extends ConsumerState<RingingScreen>
    with SingleTickerProviderStateMixin {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  late final PhotoCacheStore _photoCacheStore;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _photoCacheStore = ref.read(photoCacheStoreProvider);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    if (widget.autoInitialize) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(ref.read(ringingViewModelProvider.notifier).initialize());
      });
    }
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _pulseController.dispose();
    // Privacy rule: always clean selfie cache folder on ringing-screen dispose.
    unawaited(_photoCacheStore.clearAll());
    super.dispose();
  }

  Future<void> _onTakeSelfie() async {
    final unlocked =
        await ref.read(ringingViewModelProvider.notifier).requestTakeSelfie();
    if (unlocked && mounted) {
      unawaited(context.push('/challenge'));
    }
  }

  Future<void> _onEmergencyOff() async {
    await ref.read(ringingViewModelProvider.notifier).triggerEmergencyOff();
    if (mounted) {
      context.go('/ring/success?mode=emergency');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ringingViewModelProvider);
    final textTheme = Theme.of(context).textTheme;

    final timeString = state.alarm?.formattedTime ??
        '${_now.hour.toString().padLeft(2, '0')}:${_now.minute.toString().padLeft(2, '0')}';
    final label = state.alarm?.label ?? '';
    final dateText = DateFormat('EEE, MMM d').format(_now);
    final hasFailures = state.failedAttempts > 0;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 480,
                    minHeight: constraints.maxHeight - AppSpacing.lg * 2,
                  ),
                  child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                      // Top status badge pill (date or failed attempts)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusPill),
                          border: Border.all(
                            color: (hasFailures
                                    ? AppColors.error
                                    : AppColors.accent)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              hasFailures
                                  ? Icons.error_outline_rounded
                                  : Icons.notifications_active_rounded,
                              size: 16,
                              color: hasFailures
                                  ? AppColors.error
                                  : AppColors.accent,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              hasFailures
                                  ? '${state.failedAttempts} failed ${state.failedAttempts == 1 ? 'attempt' : 'attempts'}'
                                  : dateText,
                              style: textTheme.bodyMedium?.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: hasFailures
                                    ? AppColors.error
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      // Concentric pulsing rings behind 72px ringing clock
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          final scale = 0.92 + 0.14 * _pulseController.value;
                          final opacity = 0.45 + 0.4 * _pulseController.value;
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              Transform.scale(
                                scale: scale,
                                child: Container(
                                  width: 200,
                                  height: 200,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.accent
                                        .withValues(alpha: 0.08 * opacity),
                                    border: Border.all(
                                      color: AppColors.accent
                                          .withValues(alpha: 0.22 * opacity),
                                    ),
                                  ),
                                ),
                              ),
                              Transform.scale(
                                scale: 0.96 + 0.08 * _pulseController.value,
                                child: Container(
                                  width: 156,
                                  height: 156,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.accent
                                          .withValues(alpha: 0.35 * opacity),
                                    ),
                                  ),
                                ),
                              ),
                              child!,
                            ],
                          );
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                timeString,
                                style: textTheme.displayLarge?.copyWith(
                                  fontSize: 72,
                                  height: 1.05,
                                  letterSpacing: -2.0,
                                ),
                              ),
                            ),
                            if (label.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                label,
                                style: textTheme.headlineSmall?.copyWith(
                                  fontSize: 22,
                                  color: AppColors.accent,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      // Stitch Challenge Preview Card (240px max width)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 240),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusLg),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.xs),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusMd,
                                  ),
                                  border: Border.all(
                                    color:
                                        AppColors.accent.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: widget.challengePreviewBuilder != null
                                    ? widget
                                        .challengePreviewBuilder!(state.challenge)
                                    : ChallengeAnimation(
                                        challenge: state.challenge,
                                        size: state.showEmergencyOff ? 88 : 104,
                                      ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                state.challenge.shortCue,
                                style: textTheme.titleMedium?.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (!state.showEmergencyOff) ...[
                                const SizedBox(height: 2),
                                Text(
                                  "Today's challenge",
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (state.errorMessage != null) ...[
                            Text(
                              state.errorMessage!,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.error,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          AppButton(
                            label: 'Take selfie',
                            icon: Icons.photo_camera_rounded,
                            isLoading: state.phase == RingingPhase.unlocking,
                            onPressed: _onTakeSelfie,
                          ),
                          if (state.showEmergencyOff) ...[
                            const SizedBox(height: AppSpacing.md),
                            HoldToConfirmButton(
                              label: 'Emergency Off',
                              onConfirmed: _onEmergencyOff,
                            ),
                          ] else ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'No snooze. Pass the selfie to stop the alarm.',
                              style: textTheme.bodyMedium?.copyWith(fontSize: 13),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
