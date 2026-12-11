import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_switch.dart';
import '../domain/alarm.dart';
import '../domain/next_occurrence_calculator.dart';
import 'alarm_providers.dart';

/// Main alarm list screen with big time cards, repeat badges, and amber CTA.
class AlarmListScreen extends ConsumerWidget {
  const AlarmListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(alarmListViewModelProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarms'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: asyncState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Text(
              'Could not load alarms: $error',
              style: textTheme.bodyMedium?.copyWith(color: AppColors.error),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (state) {
          if (state.alarms.isEmpty) {
            return _EmptyAlarmsView(
              onCreateTap: () => context.push('/alarm/new'),
            );
          }

          final nextAlarmTime = state.nextActiveAlarmTime();
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              112,
            ),
            children: [
              if (nextAlarmTime != null) ...[
                _NextAlarmBanner(nextTime: nextAlarmTime),
                const SizedBox(height: AppSpacing.lg),
              ],
              for (final alarm in state.alarms) ...[
                Dismissible(
                  key: ValueKey('alarm_${alarm.id ?? alarm.hashCode}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Delete',
                          style: TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(width: AppSpacing.xs),
                        Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                          size: 24,
                        ),
                      ],
                    ),
                  ),
                  onDismissed: (_) {
                    if (alarm.id != null) {
                      ref
                          .read(alarmListViewModelProvider.notifier)
                          .deleteAlarm(alarm.id!);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Alarm deleted')),
                      );
                    }
                  },
                  child: _AlarmCard(
                    alarm: alarm,
                    onTap: () {
                      if (alarm.id != null) {
                        context.push('/alarm/${alarm.id}/edit');
                      }
                    },
                    onToggle: (enabled) {
                      ref
                          .read(alarmListViewModelProvider.notifier)
                          .toggleAlarm(alarm, isEnabled: enabled);
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/alarm/new'),
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        ),
        icon: const Icon(Icons.add_rounded, size: 24),
        label: const Text(
          'Add alarm',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    );
  }
}

class _NextAlarmBanner extends StatelessWidget {
  const _NextAlarmBanner({required this.nextTime});

  final DateTime nextTime;

  @override
  Widget build(BuildContext context) {
    final countdown = NextOccurrenceCalculator.formatCountdown(nextTime);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.accentSubtle,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.notifications_active_rounded,
            size: 18,
            color: AppColors.accent,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            'Next selfie alarm $countdown',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
    required this.alarm,
    required this.onTap,
    required this.onToggle,
  });

  final Alarm alarm;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  static const _dayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final timeColor =
        alarm.isEnabled ? AppColors.textPrimary : AppColors.textMuted;
    final secondaryColor =
        alarm.isEnabled ? AppColors.textSecondary : AppColors.textMuted;

    return AppCard(
      highlighted: alarm.isEnabled,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alarm.formattedTime,
                      style: textTheme.displayMedium?.copyWith(
                        color: timeColor,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      alarm.label.isEmpty
                          ? alarm.repeatSummary
                          : '${alarm.label} · ${alarm.repeatSummary}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: secondaryColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              AppSwitch(
                value: alarm.isEnabled,
                semanticLabel: 'Toggle ${alarm.formattedTime} alarm',
                onChanged: onToggle,
              ),
            ],
          ),
          if (alarm.repeatDays.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: List.generate(7, (index) {
                final day = index + 1;
                final active = alarm.repeatDays.contains(day);
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: active
                          ? (alarm.isEnabled
                              ? AppColors.accentSubtle
                              : AppColors.surfaceElevated)
                          : Colors.transparent,
                      border: Border.all(
                        color: active
                            ? (alarm.isEnabled
                                ? AppColors.accent
                                : AppColors.textMuted)
                            : AppColors.borderSubtle,
                      ),
                    ),
                    child: Text(
                      _dayInitials[index],
                      style: textTheme.labelMedium?.copyWith(
                        fontSize: 11,
                        color: active
                            ? (alarm.isEnabled
                                ? AppColors.accent
                                : AppColors.textMuted)
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}

class _EmptyAlarmsView extends StatelessWidget {
  const _EmptyAlarmsView({required this.onCreateTap});

  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.alarm_add_rounded,
                size: 40,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'No alarms yet',
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Set your first alarm. You will dismiss it with a quick on-device selfie challenge — no snooze.',
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: AppSpacing.primaryCtaHeight,
              child: ElevatedButton.icon(
                onPressed: onCreateTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.onAccent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text(
                  'Create first alarm',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
