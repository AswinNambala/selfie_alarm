import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_switch.dart';
import '../../../core/widgets/responsive_center.dart';
import '../domain/alarm.dart';
import '../domain/next_occurrence_calculator.dart';
import 'alarm_providers.dart';

/// Home Dashboard matching the Stitch "Minimal Dark Alarm App UI" design system.
class AlarmListScreen extends ConsumerWidget {
  const AlarmListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(alarmListViewModelProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: asyncState.when(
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
              return ResponsiveCenter(
                maxWidth: 640,
                child: Column(
                  children: [
                    const _DashboardHeader(nextAlarmTime: null),
                    Expanded(
                      child: _EmptyAlarmsView(
                        onCreateTap: () => context.push('/alarm/new'),
                      ),
                    ),
                  ],
                ),
              );
            }

            final nextAlarmTime = state.nextActiveAlarmTime();
            final nextAlarmId = _findNextAlarmId(state.alarms);

            return ResponsiveCenter(
              maxWidth: 640,
              child: Column(
                children: [
                  _DashboardHeader(nextAlarmTime: nextAlarmTime),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.xs,
                        AppSpacing.lg,
                        96,
                      ),
                      children: [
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
                                color: AppColors.errorSubtle,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusLg),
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
                            child: _StitchAlarmCard(
                              alarm: alarm,
                              isNextAlarm: alarm.id != null &&
                                  alarm.id == nextAlarmId &&
                                  alarm.isEnabled,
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
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      floatingActionButton: asyncState.value?.alarms.isNotEmpty == true
          ? Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.30),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: FloatingActionButton(
                onPressed: () => context.push('/alarm/new'),
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                elevation: 0,
                shape: const CircleBorder(),
                tooltip: 'Add alarm',
                child: const Icon(Icons.add_rounded, size: 28),
              ),
            )
          : null,
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }

  int? _findNextAlarmId(List<Alarm> alarms) {
    DateTime? earliest;
    int? earliestId;
    for (final alarm in alarms) {
      if (!alarm.isEnabled) continue;
      final candidate = NextOccurrenceCalculator.nextTrigger(alarm);
      if (earliest == null || candidate.isBefore(earliest)) {
        earliest = candidate;
        earliestId = alarm.id;
      }
    }
    return earliestId;
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.nextAlarmTime});

  final DateTime? nextAlarmTime;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        'assets/logo.png',
                        width: 28,
                        height: 28,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        'Selfie Alarm',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineSmall?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.25,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                'No snooze',
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (nextAlarmTime != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.7),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      'Next alarm ${NextOccurrenceCalculator.formatCountdown(nextAlarmTime!)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StitchAlarmCard extends StatelessWidget {
  const _StitchAlarmCard({
    required this.alarm,
    required this.isNextAlarm,
    required this.onTap,
    required this.onToggle,
  });

  final Alarm alarm;
  final bool isNextAlarm;
  final VoidCallback onTap;
  final ValueChanged<bool> onToggle;

  static const _dayInitials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  String _format12Hour(Alarm a) {
    final period = a.hour >= 12 ? 'PM' : 'AM';
    final h12 = a.hour % 12 == 0 ? 12 : a.hour % 12;
    return '${h12.toString().padLeft(2, '0')}:${a.minute.toString().padLeft(2, '0')} $period';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bgColor =
        alarm.isEnabled ? AppColors.surface : AppColors.surfaceContainerLow;
    final borderColor = isNextAlarm
        ? AppColors.accent.withValues(alpha: 0.55)
        : alarm.isEnabled
            ? AppColors.borderSubtle
            : AppColors.borderSubtle.withValues(alpha: 0.5);

    final timeColor = alarm.isEnabled
        ? AppColors.textPrimary
        : AppColors.textPrimary.withValues(alpha: 0.65);

    return AnimatedContainer(
      duration: AppSpacing.fastDuration,
      curve: const Cubic(0.2, 0, 0, 1),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: borderColor),
        boxShadow: isNextAlarm
            ? [
                BoxShadow(
                  color: AppColors.accent.withValues(alpha: 0.14),
                  blurRadius: 24,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _format12Hour(alarm),
                            style: textTheme.headlineLarge?.copyWith(
                              fontSize: 32,
                              height: 1.12,
                              letterSpacing: -0.5,
                              color: timeColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          if (alarm.label.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              alarm.label,
                              style: textTheme.bodyMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(
                                Icons.face_rounded,
                                size: 15,
                                color: isNextAlarm
                                    ? AppColors.accent
                                    : AppColors.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  'Selfie to dismiss',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: isNextAlarm
                                        ? AppColors.accent
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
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
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: List.generate(7, (index) {
                    final day = index + 1;
                    final active = alarm.repeatDays.contains(day);
                    final fillColor = active
                        ? (alarm.isEnabled
                            ? AppColors.accent
                            : AppColors.surfaceElevated)
                        : AppColors.surfaceElevated;
                    final textColor = active
                        ? (alarm.isEnabled
                            ? AppColors.onAccent
                            : AppColors.textPrimary)
                        : AppColors.textSecondary;
                    final dayBorder = active && !alarm.isEnabled
                        ? Border.all(color: AppColors.outline)
                        : null;

                    return Expanded(
                      child: Center(
                        child: Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: fillColor,
                            shape: BoxShape.circle,
                            border: dayBorder,
                          ),
                          child: Text(
                            _dayInitials[index],
                            style: textTheme.labelMedium?.copyWith(
                              color: textColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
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
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.45),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withValues(alpha: 0.18),
                    blurRadius: 32,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: Image.asset(
                  'assets/logo.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'No alarms yet',
              style: textTheme.headlineSmall?.copyWith(fontSize: 22),
            ),
            const SizedBox(height: AppSpacing.xs),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 260),
              child: Text(
                'Set an alarm and wake up with one quick selfie challenge.',
                style: textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Add your first alarm',
              icon: Icons.add_rounded,
              isExpanded: false,
              onPressed: onCreateTap,
            ),
          ],
        ),
      ),
    );
  }
}
