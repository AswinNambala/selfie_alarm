import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/photo_cache_cleaner.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../challenge/domain/challenge_type.dart';
import '../../challenge/presentation/challenge_animation.dart';
import 'hold_to_confirm_button.dart';
import 'ringing_providers.dart';
import 'ringing_view_model.dart';

/// Lock-screen full-screen alarm UI. No snooze button.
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

class _RingingScreenState extends ConsumerState<RingingScreen> {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  late final PhotoCacheStore _photoCacheStore;

  @override
  void initState() {
    super.initState();
    _photoCacheStore = ref.read(photoCacheStoreProvider);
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

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.lg,
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        timeString,
                        style: textTheme.displayLarge?.copyWith(fontSize: 72),
                      ),
                      if (label.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          label,
                          style: textTheme.headlineSmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const Spacer(),
                      const SizedBox(height: AppSpacing.md),
                      AppCard(
                        highlighted: true,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          children: [
                            if (widget.challengePreviewBuilder != null)
                              widget.challengePreviewBuilder!(state.challenge)
                            else
                              ChallengeAnimation(
                                challenge: state.challenge,
                                size: 120,
                              ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              state.challenge.shortCue,
                              style: textTheme.headlineLarge?.copyWith(
                                color: AppColors.accent,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              state.challenge.description,
                              style: textTheme.bodyMedium,
                              textAlign: TextAlign.center,
                            ),
                            if (state.failedAttempts > 0) ...[
                              const SizedBox(height: AppSpacing.sm),
                              _AttemptStatusPill(
                                failedAttempts: state.failedAttempts,
                                reason: state.lastFailureReason,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Spacer(),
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
                        icon: Icons.camera_front_rounded,
                        isLoading: state.phase == RingingPhase.unlocking,
                        onPressed: _onTakeSelfie,
                      ),
                      if (state.showEmergencyOff) ...[
                        const SizedBox(height: AppSpacing.md),
                        HoldToConfirmButton(
                          label: 'Emergency Off (hold 2s)',
                          onConfirmed: _onEmergencyOff,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xs),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttemptStatusPill extends StatelessWidget {
  const _AttemptStatusPill({
    required this.failedAttempts,
    this.reason,
  });

  final int failedAttempts;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final text = reason != null && reason!.isNotEmpty
        ? 'Attempt $failedAttempts failed · $reason'
        : 'Attempt $failedAttempts failed · Try again';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.errorSubtle,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: AppColors.error,
            ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
