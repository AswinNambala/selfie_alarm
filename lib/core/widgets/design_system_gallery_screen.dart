import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_day_chip.dart';
import 'app_switch.dart';
import 'section_header.dart';

/// Interactive preview gallery for the Selfie Alarm design system.
class DesignSystemGalleryScreen extends StatefulWidget {
  const DesignSystemGalleryScreen({super.key});

  @override
  State<DesignSystemGalleryScreen> createState() =>
      _DesignSystemGalleryScreenState();
}

class _DesignSystemGalleryScreenState extends State<DesignSystemGalleryScreen> {
  bool _switchValue = true;
  final Set<int> _selectedDays = {1, 2, 3, 4, 5};

  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Design System'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const SectionHeader(
            title: 'Clock & Typography',
            subtitle: 'Inter with tabular figures for crisp low-light legibility',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            highlighted: _switchValue,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('06:30', style: textTheme.displayMedium),
                    const SizedBox(height: AppSpacing.xxs),
                    Text('Morning Run', style: textTheme.bodyMedium),
                  ],
                ),
                AppSwitch(
                  value: _switchValue,
                  semanticLabel: 'Sample alarm toggle',
                  onChanged: (value) => setState(() => _switchValue = value),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Repeat Days',
            subtitle: '48dp accessible touch targets',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: List.generate(_dayLabels.length, (index) {
                final day = index + 1;
                final isSelected = _selectedDays.contains(day);
                return Expanded(
                  child: Center(
                    child: AppDayChip(
                      label: _dayLabels[index],
                      selected: isSelected,
                      onTap: () {
                        setState(() {
                          if (isSelected) {
                            _selectedDays.remove(day);
                          } else {
                            _selectedDays.add(day);
                          }
                        });
                      },
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(
            title: 'Actions',
            subtitle: '56dp primary, secondary, and emergency buttons',
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Take selfie',
            icon: Icons.camera_alt_rounded,
            onPressed: () {},
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Test alarm in 1 minute',
            icon: Icons.alarm_rounded,
            variant: AppButtonVariant.secondary,
            onPressed: () {},
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Hold for Emergency Off',
            icon: Icons.warning_amber_rounded,
            variant: AppButtonVariant.danger,
            onPressed: () {},
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Palette'),
          const SizedBox(height: AppSpacing.sm),
          const Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _ColorSwatch(label: 'BG', color: AppColors.background),
              _ColorSwatch(label: 'Surface', color: AppColors.surface),
              _ColorSwatch(label: 'Accent', color: AppColors.accent),
              _ColorSwatch(label: 'Error', color: AppColors.error),
              _ColorSwatch(label: 'Success', color: AppColors.success),
            ],
          ),
        ],
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 68,
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderSubtle),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(label, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}
