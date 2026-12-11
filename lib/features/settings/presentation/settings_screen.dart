import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_switch.dart';
import '../../../core/widgets/section_header.dart';
import '../../challenge/domain/challenge_type.dart';
import '../../challenge/domain/validation_config.dart';
import 'reliability_check_view_model.dart';
import 'settings_providers.dart';

/// Settings screen for enabled challenges, validation sensitivity, and reliability check.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSettings = ref.watch(settingsViewModelProvider);
    final asyncReliability = ref.watch(reliabilityCheckViewModelProvider);
    final settingsVm = ref.read(settingsViewModelProvider.notifier);
    final reliabilityVm = ref.read(reliabilityCheckViewModelProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
      body: asyncSettings.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.accent),
        ),
        error: (error, _) => Center(child: Text('Error: $error')),
        data: (settings) {
          final reliability =
              asyncReliability.value ?? const ReliabilityStatus();

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              const SectionHeader(
                title: 'Selfie challenges',
                subtitle: 'At least one challenge must stay enabled',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs,
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < ChallengeType.values.length; i++) ...[
                      if (i > 0) const Divider(),
                      _ChallengeToggleRow(
                        challenge: ChallengeType.values[i],
                        enabled: settings.enabledChallenges
                            .contains(ChallengeType.values[i]),
                        onChanged: (_) async {
                          final ok = await settingsVm
                              .toggleChallenge(ChallengeType.values[i]);
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'At least one challenge must stay enabled.',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionHeader(
                title: 'Validation sensitivity',
                subtitle: 'Adjust how strict face and pose detection should be',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  children: ChallengeSensitivity.values.map((level) {
                    final selected = settings.sensitivity == level;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _SensitivityChip(
                          label: level.name[0].toUpperCase() +
                              level.name.substring(1),
                          selected: selected,
                          onTap: () => settingsVm.setSensitivity(level),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionHeader(
                title: 'Reliability check',
                subtitle:
                    'Ensure alarms ring on time even with Doze or battery saver on',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                highlighted: !reliability.allReady,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${reliability.readyCount} / 5 checks passed',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: reliability.allReady
                                        ? AppColors.success
                                        : AppColors.accent,
                                  ),
                        ),
                        IconButton(
                          tooltip: 'Refresh status',
                          icon: const Icon(Icons.refresh_rounded, size: 20),
                          onPressed: reliabilityVm.refresh,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Test alarm in 1 minute',
                      icon: Icons.alarm_on_rounded,
                      onPressed: () async {
                        await settingsVm.scheduleTestAlarmInOneMinute();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Test alarm scheduled for 1 minute from now. Lock your screen to test!',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Battery optimization settings',
                      icon: Icons.battery_saver_rounded,
                      variant: AppButtonVariant.secondary,
                      onPressed: reliabilityVm.openBatterySettings,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Permissions & OEM setup guide',
                      icon: Icons.shield_outlined,
                      variant: AppButtonVariant.secondary,
                      onPressed: () => context.push('/onboarding'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              const SectionHeader(
                title: 'Calibration',
                subtitle:
                    'Show live head angle, eye/smile probabilities, and luminance on camera',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Debug calibration overlay',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'You can also long-press the challenge banner on camera',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    AppSwitch(
                      value: settings.showDebugOverlay,
                      semanticLabel: 'Debug calibration overlay',
                      onChanged: settingsVm.setShowDebugOverlay,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChallengeToggleRow extends StatelessWidget {
  const _ChallengeToggleRow({
    required this.challenge,
    required this.enabled,
    required this.onChanged,
  });

  final ChallengeType challenge;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  challenge.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  challenge.description,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          AppSwitch(
            value: enabled,
            semanticLabel: challenge.title,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _SensitivityChip extends StatelessWidget {
  const _SensitivityChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: AnimatedContainer(
        duration: AppSpacing.fastDuration,
        height: AppSpacing.minTouchTarget,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 14,
                color: selected ? AppColors.onAccent : AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
        ),
      ),
    );
  }
}
