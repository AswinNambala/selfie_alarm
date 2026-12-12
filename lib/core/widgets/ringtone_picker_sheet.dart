import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Action chosen in [showRingtonePickerSheet].
enum RingtonePickerAction {
  useDefault,
  pickSystemRingtone,
  pickAudioFile,
}

/// Stitch-styled dark modal bottom sheet letting the user choose between:
/// - Default ringtone (from Settings or Android system default)
/// - All phone ringtones (Android system ringtone picker)
/// - Any audio file from phone storage (MP3, M4A, WAV, OGG)
Future<RingtonePickerAction?> showRingtonePickerSheet(
  BuildContext context, {
  required String title,
  required String defaultOptionTitle,
  required String defaultOptionSubtitle,
  required bool isUsingDefault,
}) {
  return showModalBottomSheet<RingtonePickerAction>(
    context: context,
    isScrollControlled: true,
    constraints: const BoxConstraints(maxWidth: 520),
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.outline,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.md),
              _PickerOptionTile(
                icon: Icons.notifications_active_rounded,
                title: defaultOptionTitle,
                subtitle: defaultOptionSubtitle,
                selected: isUsingDefault,
                onTap: () => Navigator.of(context)
                    .pop(RingtonePickerAction.useDefault),
              ),
              const SizedBox(height: AppSpacing.xs),
              _PickerOptionTile(
                icon: Icons.library_music_rounded,
                title: 'Choose from phone ringtones',
                subtitle: 'Browse all alarm & system tones on your phone',
                selected: false,
                onTap: () => Navigator.of(context)
                    .pop(RingtonePickerAction.pickSystemRingtone),
              ),
              const SizedBox(height: AppSpacing.xs),
              _PickerOptionTile(
                icon: Icons.folder_open_rounded,
                title: 'Choose audio file from storage',
                subtitle: 'Pick any MP3, M4A, WAV, or song from device storage',
                selected: false,
                onTap: () => Navigator.of(context)
                    .pop(RingtonePickerAction.pickAudioFile),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PickerOptionTile extends StatelessWidget {
  const _PickerOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryContainer : AppColors.surfaceElevated,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(
              color: selected
                  ? AppColors.accent.withValues(alpha: 0.5)
                  : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: selected ? AppColors.accent : AppColors.textPrimary,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: selected
                                ? AppColors.onPrimaryContainer
                                : AppColors.textPrimary,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.accent,
                  size: 20,
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
