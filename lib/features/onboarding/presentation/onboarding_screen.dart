import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/responsive_center.dart';
import '../../../core/widgets/section_header.dart';
import '../../settings/presentation/reliability_check_view_model.dart';
import '../../settings/presentation/settings_providers.dart';

/// Onboarding and reliability setup screen with plain-English permission explanations
/// and OEM battery optimization guidance (Xiaomi, Oppo, Vivo, Samsung).
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  static const _oemGuides = <({String brand, String steps})>[
    (
      brand: 'Xiaomi / MIUI / HyperOS',
      steps:
          'Settings → Apps → Manage apps → Selfie Alarm → enable Autostart, set Battery saver to "No restrictions", and lock the app in Recents.',
    ),
    (
      brand: 'Oppo / Realme / ColorOS',
      steps:
          'Settings → Apps → Selfie Alarm → Battery usage → enable "Allow background activity" and "Allow auto-launch". Disable Sleep Standby Optimization.',
    ),
    (
      brand: 'Vivo / iQOO / FuntouchOS',
      steps:
          'Settings → Battery → Background power consumption → set Selfie Alarm to "Don\'t restrict" / High background power, and enable Autostart.',
    ),
    (
      brand: 'Samsung / One UI',
      steps:
          'Settings → Apps → Selfie Alarm → Battery → select "Unrestricted", and remove Selfie Alarm from Sleeping / Deep Sleeping apps.',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncStatus = ref.watch(reliabilityCheckViewModelProvider);
    final reliabilityVm = ref.read(reliabilityCheckViewModelProvider.notifier);
    final settingsVm = ref.read(settingsViewModelProvider.notifier);
    final status = asyncStatus.value ?? const ReliabilityStatus();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarm Setup'),
        actions: [
          IconButton(
            tooltip: 'Refresh checks',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: reliabilityVm.refresh,
          ),
        ],
      ),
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
            title: 'Required permissions',
            subtitle:
                'Grant these so your alarm rings reliably over the lock screen and verifies your selfie on-device',
          ),
          const SizedBox(height: AppSpacing.md),
          _PermissionStepCard(
            title: 'Camera',
            explanation:
                'Used only during the selfie challenge to verify your pose on-device. Photos are deleted immediately and never saved to your gallery.',
            granted: status.cameraGranted,
            actionLabel: 'Allow camera',
            onAction: reliabilityVm.requestCamera,
          ),
          const SizedBox(height: AppSpacing.sm),
          _PermissionStepCard(
            title: 'Notifications',
            explanation:
                'Shows the full-screen alarm alert while ringing and posts a Missed Alarm notice if unanswered for 5 minutes.',
            granted: status.notificationsGranted,
            actionLabel: 'Allow notifications',
            onAction: reliabilityVm.requestNotifications,
          ),
          const SizedBox(height: AppSpacing.sm),
          _PermissionStepCard(
            title: 'Exact alarms',
            explanation:
                'Lets Android wake your phone at the exact alarm minute even during Doze mode.',
            granted: status.exactAlarmsAllowed,
            actionLabel: 'Open exact alarm settings',
            onAction: reliabilityVm.openExactAlarmSettings,
          ),
          const SizedBox(height: AppSpacing.sm),
          _PermissionStepCard(
            title: 'Full-screen lock-screen alert',
            explanation:
                'Allows the ringing screen to appear over your lock screen immediately when the alarm fires.',
            granted: status.fullScreenIntentAllowed,
            actionLabel: 'Open full-screen settings',
            onAction: reliabilityVm.openFullScreenIntentSettings,
          ),
          const SizedBox(height: AppSpacing.sm),
          _PermissionStepCard(
            title: 'Battery optimization exemption',
            explanation:
                'Prevents Android from silencing or killing the ringing service while your phone is asleep.',
            granted: status.batteryUnrestricted,
            actionLabel: 'Open battery settings',
            onAction: reliabilityVm.openBatterySettings,
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Manufacturer battery tips',
            subtitle:
                'Some Android phones aggressively restrict background alarms. Follow your brand steps below:',
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final guide in _oemGuides) ...[
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    guide.brand,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.accent,
                        ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    guide.steps,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Test alarm in 1 minute',
            icon: Icons.alarm_on_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () async {
              await settingsVm.scheduleTestAlarmInOneMinute();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Test alarm set for 1 minute from now. Lock your phone to verify!',
                    ),
                  ),
                );
              }
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Continue to Alarms',
            icon: Icons.check_rounded,
            onPressed: () async {
              await settingsVm.setOnboardingCompleted(true);
              if (context.mounted) {
                context.go('/');
              }
            },
          ),
        ],
        ),
      ),
    );
  }
}

class _PermissionStepCard extends StatelessWidget {
  const _PermissionStepCard({
    required this.title,
    required this.explanation,
    required this.granted,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String explanation;
  final bool granted;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      highlighted: !granted,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                granted
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: granted ? AppColors.success : AppColors.accent,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                granted ? 'Ready' : 'Action needed',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: granted ? AppColors.success : AppColors.accent,
                    ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            explanation,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (!granted) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: AppSpacing.minTouchTarget,
              child: OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: const BorderSide(color: AppColors.accent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                ),
                child: Text(actionLabel),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
