import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_bottom_nav.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/responsive_center.dart';
import '../../../core/widgets/ringtone_picker_sheet.dart';
import '../../../core/widgets/section_header.dart';
import '../domain/app_settings.dart';
import 'reliability_check_view_model.dart';
import 'settings_providers.dart';

/// Settings screen for default alarm ringtone, reliability checks, and OEM setup.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _openDefaultRingtonePicker(
    BuildContext context,
    WidgetRef ref,
    AppSettings settings,
  ) async {
    final action = await showRingtonePickerSheet(
      context,
      title: 'Default alarm ringtone',
      defaultOptionTitle: 'System default alarm',
      defaultOptionSubtitle: 'Use Android default alarm tone',
      isUsingDefault: settings.defaultSoundUri == null,
    );
    if (action == null) return;
    final vm = ref.read(settingsViewModelProvider.notifier);
    switch (action) {
      case RingtonePickerAction.useDefault:
        await vm.resetDefaultRingtone();
      case RingtonePickerAction.pickSystemRingtone:
        await vm.pickDefaultSystemRingtone();
      case RingtonePickerAction.pickAudioFile:
        await vm.pickDefaultAudioFile();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSettings = ref.watch(settingsViewModelProvider);
    final asyncReliability = ref.watch(reliabilityCheckViewModelProvider);
    final settingsVm = ref.read(settingsViewModelProvider.notifier);
    final reliabilityVm = ref.read(reliabilityCheckViewModelProvider.notifier);
    final settings = asyncSettings.value ?? const AppSettings();
    final reliability = asyncReliability.value ?? const ReliabilityStatus();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 1),
      body: ResponsiveCenter(
        maxWidth: 640,
        child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          const SectionHeader(
            title: 'Default alarm ringtone',
            subtitle:
                'Applies to all alarms unless an alarm has its own custom ringtone',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            onTap: () => _openDefaultRingtonePicker(context, ref, settings),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.accentSubtle,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.music_note_rounded,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        settings.displayDefaultRingtone,
                        style: Theme.of(context).textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tap to choose from phone ringtones or storage',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Selfie challenge',
            subtitle: 'Smile at the camera to turn off your alarm',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppColors.accentSubtle,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.sentiment_satisfied_alt_rounded,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Big Smile',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Easy on-device smile detection. Photos are deleted immediately.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ],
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
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
        ],
        ),
      ),
    );
  }
}
