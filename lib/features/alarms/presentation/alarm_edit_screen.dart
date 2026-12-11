import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_day_chip.dart';
import '../../../core/widgets/app_switch.dart';
import '../../../core/widgets/section_header.dart';
import 'alarm_providers.dart';

/// Create or edit an alarm with time picker, label, repeat days, sound, vibration, and gradual volume.
class AlarmEditScreen extends ConsumerStatefulWidget {
  const AlarmEditScreen({super.key, this.alarmId});

  final int? alarmId;

  @override
  ConsumerState<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends ConsumerState<AlarmEditScreen> {
  final _labelController = TextEditingController();
  bool _initialized = false;

  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  static const _dayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const _soundOptions = <(String?, String)>[
    (null, 'System default alarm'),
    ('gentle_chime', 'Gentle morning chime'),
    ('bright_pulse', 'Bright studio pulse'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final vm = ref.read(alarmEditViewModelProvider.notifier);
      if (widget.alarmId != null) {
        await vm.loadAlarm(widget.alarmId!);
      } else {
        vm.initForCreate();
      }
      if (!mounted) return;
      _labelController.text = ref.read(alarmEditViewModelProvider).label;
      setState(() => _initialized = true);
    });
  }

  @override
  void dispose() {
    _labelController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final state = ref.read(alarmEditViewModelProvider);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: state.hour, minute: state.minute),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.accent,
                  onPrimary: AppColors.onAccent,
                  surface: AppColors.surface,
                  onSurface: AppColors.textPrimary,
                ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null) {
      ref
          .read(alarmEditViewModelProvider.notifier)
          .setTime(hour: picked.hour, minute: picked.minute);
    }
  }

  Future<void> _save() async {
    final saved = await ref.read(alarmEditViewModelProvider.notifier).save();
    if (saved != null && mounted) {
      context.pop();
    }
  }

  Future<void> _delete() async {
    final deleted =
        await ref.read(alarmEditViewModelProvider.notifier).delete();
    if (deleted && mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(alarmEditViewModelProvider);
    final vm = ref.read(alarmEditViewModelProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    final formattedTime =
        '${state.hour.toString().padLeft(2, '0')}:${state.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(
        title: Text(state.isEditing ? 'Edit alarm' : 'New alarm'),
        actions: [
          if (state.isEditing)
            IconButton(
              tooltip: 'Delete alarm',
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.error),
              onPressed: state.isSaving ? null : _delete,
            ),
        ],
      ),
      body: (!_initialized || state.isLoading)
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                AppCard(
                  highlighted: true,
                  onTap: _pickTime,
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.xl,
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    children: [
                      Text(
                        'TAP TO SET TIME',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.accent,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        formattedTime,
                        style: textTheme.displayLarge,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Repeat'),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.md,
                  ),
                  child: Row(
                    children: List.generate(7, (index) {
                      final day = index + 1;
                      return Expanded(
                        child: Center(
                          child: AppDayChip(
                            label: _dayLabels[index],
                            semanticLabel: _dayNames[index],
                            selected: state.repeatDays.contains(day),
                            onTap: () => vm.toggleRepeatDay(day),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Label'),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _labelController,
                  onChanged: vm.setLabel,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Morning workout, Standup',
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Sound & behavior'),
                const SizedBox(height: AppSpacing.sm),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String?>(
                        initialValue: state.soundUri,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Alarm sound',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                        dropdownColor: AppColors.surfaceElevated,
                        items: _soundOptions
                            .map(
                              (opt) => DropdownMenuItem<String?>(
                                value: opt.$1,
                                child: Text(
                                  opt.$2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: vm.setSoundUri,
                      ),
                      const Divider(),
                      _SettingToggleRow(
                        title: 'Vibration',
                        subtitle: 'Vibrate continuously while ringing',
                        value: state.vibrate,
                        onChanged: vm.setVibrate,
                      ),
                      const Divider(),
                      _SettingToggleRow(
                        title: 'Gradual volume',
                        subtitle: 'Ramp alarm volume gently over 30 seconds',
                        value: state.gradualVolume,
                        onChanged: vm.setGradualVolume,
                      ),
                    ],
                  ),
                ),
                if (state.errorMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    state.errorMessage!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: state.isEditing ? 'Save changes' : 'Save alarm',
                  icon: Icons.check_rounded,
                  isLoading: state.isSaving,
                  onPressed: _save,
                ),
              ],
            ),
    );
  }
}

class _SettingToggleRow extends StatelessWidget {
  const _SettingToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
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
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),
          AppSwitch(
            value: value,
            semanticLabel: title,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
