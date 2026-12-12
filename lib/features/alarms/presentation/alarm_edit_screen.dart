import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_day_chip.dart';
import '../../../core/widgets/app_switch.dart';
import '../../../core/widgets/ringtone_picker_sheet.dart';
import '../../settings/domain/app_settings.dart';
import '../../settings/presentation/settings_providers.dart';
import 'alarm_providers.dart';

/// Add/Edit Alarm styled after the Stitch Dark Bottom Sheet with 3-column time wheel & quick presets.
class AlarmEditScreen extends ConsumerStatefulWidget {
  const AlarmEditScreen({super.key, this.alarmId});

  final int? alarmId;

  @override
  ConsumerState<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends ConsumerState<AlarmEditScreen> {
  final _labelController = TextEditingController();
  FixedExtentScrollController? _hourController;
  FixedExtentScrollController? _minuteController;
  FixedExtentScrollController? _periodController;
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
      final s = ref.read(alarmEditViewModelProvider);
      _labelController.text = s.label;
      _syncWheelControllers(s.hour, s.minute);
      setState(() => _initialized = true);
    });
  }

  void _syncWheelControllers(int hour24, int minute) {
    final isPm = hour24 >= 12;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final hourIdx = hour12 - 1;
    final periodIdx = isPm ? 1 : 0;

    if (_hourController == null) {
      _hourController = FixedExtentScrollController(initialItem: hourIdx);
      _minuteController = FixedExtentScrollController(initialItem: minute);
      _periodController = FixedExtentScrollController(initialItem: periodIdx);
    } else {
      if (_hourController!.hasClients) _hourController!.jumpToItem(hourIdx);
      if (_minuteController!.hasClients) _minuteController!.jumpToItem(minute);
      if (_periodController!.hasClients) {
        _periodController!.jumpToItem(periodIdx);
      }
    }
  }

  @override
  void dispose() {
    _labelController.dispose();
    _hourController?.dispose();
    _minuteController?.dispose();
    _periodController?.dispose();
    super.dispose();
  }

  void _updateFromWheel({int? hour12, int? minute, bool? isPm}) {
    final s = ref.read(alarmEditViewModelProvider);
    final currentIsPm = s.hour >= 12;
    final currentHour12 = s.hour % 12 == 0 ? 12 : s.hour % 12;

    final h12 = hour12 ?? currentHour12;
    final m = minute ?? s.minute;
    final pm = isPm ?? currentIsPm;

    final h24 = pm ? (h12 == 12 ? 12 : h12 + 12) : (h12 == 12 ? 0 : h12);
    ref
        .read(alarmEditViewModelProvider.notifier)
        .setTime(hour: h24, minute: m);
  }

  void _applyOffsetMinutes(int deltaMinutes) {
    final target = DateTime.now().add(Duration(minutes: deltaMinutes));
    ref
        .read(alarmEditViewModelProvider.notifier)
        .setTime(hour: target.hour, minute: target.minute);
    _syncWheelControllers(target.hour, target.minute);
  }

  void _toggleWeekdaysPreset() {
    const weekdays = {1, 2, 3, 4, 5};
    final s = ref.read(alarmEditViewModelProvider);
    final vm = ref.read(alarmEditViewModelProvider.notifier);
    final allSelected = setEquals(s.repeatDays, weekdays);
    for (var day = 1; day <= 7; day++) {
      final shouldBeSelected = !allSelected && weekdays.contains(day);
      final currentlySelected = s.repeatDays.contains(day);
      if (shouldBeSelected != currentlySelected) {
        vm.toggleRepeatDay(day);
      }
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

  Future<void> _openRingtonePicker() async {
    final editState = ref.read(alarmEditViewModelProvider);
    final settings =
        ref.read(settingsViewModelProvider).value ?? const AppSettings();
    final action = await showRingtonePickerSheet(
      context,
      title: 'Alarm ringtone',
      defaultOptionTitle: 'Default from Settings',
      defaultOptionSubtitle: settings.displayDefaultRingtone,
      isUsingDefault: !editState.hasCustomSound,
    );
    if (!mounted || action == null) return;
    final vm = ref.read(alarmEditViewModelProvider.notifier);
    switch (action) {
      case RingtonePickerAction.useDefault:
        vm.setSoundUri(null);
      case RingtonePickerAction.pickSystemRingtone:
        await vm.pickSystemRingtone();
      case RingtonePickerAction.pickAudioFile:
        await vm.pickAudioFile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(alarmEditViewModelProvider);
    final settings =
        ref.watch(settingsViewModelProvider).value ?? const AppSettings();
    final vm = ref.read(alarmEditViewModelProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    final ringtoneLabel = state.hasCustomSound
        ? (state.soundTitle ?? 'Custom ringtone')
        : 'Default (${settings.displayDefaultRingtone})';

    const weekdays = {1, 2, 3, 4, 5};
    final weekdaysSelected = setEquals(state.repeatDays, weekdays);

    return Scaffold(
      backgroundColor: AppColors.surfaceDim,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const SizedBox(height: AppSpacing.xs),
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      border: const Border(
                        top: BorderSide(color: AppColors.borderSubtle),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.6),
                          blurRadius: 40,
                          offset: const Offset(0, -12),
                        ),
                      ],
                    ),
                child: (!_initialized || state.isLoading)
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.accent,
                        ),
                      )
                    : Column(
                        children: [
                          const SizedBox(height: AppSpacing.sm),
                          // Drag handle
                          Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.outline,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusPill),
                            ),
                          ),
                          // Sheet header
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.lg,
                              AppSpacing.sm,
                              AppSpacing.lg,
                              AppSpacing.xs,
                            ),
                            child: Row(
                              children: [
                                _CircleHeaderButton(
                                  icon: Icons.close_rounded,
                                  color: AppColors.textPrimary,
                                  tooltip: 'Close',
                                  onPressed: () => context.pop(),
                                ),
                                Expanded(
                                  child: Text(
                                    state.isEditing
                                        ? 'Edit Alarm'
                                        : 'New Alarm',
                                    textAlign: TextAlign.center,
                                    style: textTheme.titleMedium?.copyWith(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (state.isEditing)
                                  _CircleHeaderButton(
                                    icon: Icons.delete_outline_rounded,
                                    color: AppColors.error,
                                    tooltip: 'Delete alarm',
                                    onPressed: state.isSaving ? null : _delete,
                                  )
                                else
                                  const SizedBox(width: 48, height: 48),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.sm,
                                AppSpacing.lg,
                                AppSpacing.xl,
                              ),
                              children: [
                                // Stitch 3-column time wheel picker
                                _StitchTimeWheel(
                                  hour24: state.hour,
                                  minute: state.minute,
                                  hourController: _hourController!,
                                  minuteController: _minuteController!,
                                  periodController: _periodController!,
                                  onHour12Changed: (h12) =>
                                      _updateFromWheel(hour12: h12),
                                  onMinuteChanged: (m) =>
                                      _updateFromWheel(minute: m),
                                  onPeriodChanged: (pm) =>
                                      _updateFromWheel(isPm: pm),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                // Quick presets row
                                Row(
                                  children: [
                                    Expanded(
                                      child: _PresetChip(
                                        label: '+15m',
                                        selected: false,
                                        onTap: () => _applyOffsetMinutes(15),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      child: _PresetChip(
                                        label: '+30m',
                                        selected: false,
                                        onTap: () => _applyOffsetMinutes(30),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      child: _PresetChip(
                                        label: 'Weekdays',
                                        selected: weekdaysSelected,
                                        onTap: _toggleWeekdaysPreset,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                // Grouped Stitch settings card
                                Container(
                                  decoration: BoxDecoration(
                                    color: AppColors.surfaceElevated,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusMd,
                                    ),
                                    border: Border.all(
                                      color: AppColors.borderSubtle,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          AppSpacing.md,
                                          AppSpacing.md,
                                          AppSpacing.md,
                                          AppSpacing.xs,
                                        ),
                                        child: Text(
                                          'Repeat',
                                          style: textTheme.titleMedium,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          AppSpacing.xs,
                                          0,
                                          AppSpacing.xs,
                                          AppSpacing.sm,
                                        ),
                                        child: Row(
                                          children: List.generate(7, (index) {
                                            final day = index + 1;
                                            return Expanded(
                                              child: Center(
                                                child: AppDayChip(
                                                  label: _dayLabels[index],
                                                  semanticLabel:
                                                      _dayNames[index],
                                                  selected: state.repeatDays
                                                      .contains(day),
                                                  onTap: () =>
                                                      vm.toggleRepeatDay(day),
                                                ),
                                              ),
                                            );
                                          }),
                                        ),
                                      ),
                                      const Divider(),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.md,
                                          vertical: AppSpacing.xs,
                                        ),
                                        child: TextField(
                                          controller: _labelController,
                                          onChanged: vm.setLabel,
                                          textInputAction: TextInputAction.done,
                                          decoration: const InputDecoration(
                                            labelText: 'Label',
                                            hintText: 'Morning Workout',
                                            filled: false,
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            contentPadding: EdgeInsets.zero,
                                          ),
                                        ),
                                      ),
                                      const Divider(),
                                      InkWell(
                                        onTap: _openRingtonePicker,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.md,
                                            vertical: AppSpacing.md,
                                          ),
                                          child: Row(
                                            children: [
                                              Text(
                                                'Ringtone',
                                                style: textTheme.titleMedium,
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.md,
                                              ),
                                              Expanded(
                                                child: Text(
                                                  ringtoneLabel,
                                                  textAlign: TextAlign.right,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: textTheme.bodyMedium
                                                      ?.copyWith(
                                                    color: state.hasCustomSound
                                                        ? AppColors.accent
                                                        : AppColors
                                                            .textSecondary,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Icon(
                                                Icons.chevron_right_rounded,
                                                color: AppColors.textSecondary,
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const Divider(),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.md,
                                          vertical: AppSpacing.xxs,
                                        ),
                                        child: _SettingToggleRow(
                                          title: 'Vibration',
                                          value: state.vibrate,
                                          onChanged: vm.setVibrate,
                                        ),
                                      ),
                                      const Divider(),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpacing.md,
                                          vertical: AppSpacing.xxs,
                                        ),
                                        child: _SettingToggleRow(
                                          title: 'Gradual volume',
                                          value: state.gradualVolume,
                                          onChanged: vm.setGradualVolume,
                                        ),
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
                                const SizedBox(height: AppSpacing.lg),
                                AppButton(
                                  label: 'Save Alarm',
                                  isLoading: state.isSaving,
                                  onPressed: _save,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleHeaderButton extends StatelessWidget {
  const _CircleHeaderButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
        color: AppColors.surfaceElevated,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: color, size: 22),
        onPressed: onPressed,
      ),
    );
  }
}

class _StitchTimeWheel extends StatelessWidget {
  const _StitchTimeWheel({
    required this.hour24,
    required this.minute,
    required this.hourController,
    required this.minuteController,
    required this.periodController,
    required this.onHour12Changed,
    required this.onMinuteChanged,
    required this.onPeriodChanged,
  });

  final int hour24;
  final int minute;
  final FixedExtentScrollController hourController;
  final FixedExtentScrollController minuteController;
  final FixedExtentScrollController periodController;
  final ValueChanged<int> onHour12Changed;
  final ValueChanged<int> onMinuteChanged;
  final ValueChanged<bool> onPeriodChanged;

  @override
  Widget build(BuildContext context) {
    final isPm = hour24 >= 12;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;

    return Container(
      height: 168,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Center active selection band
          Container(
            height: 48,
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.35),
              ),
            ),
          ),
          Row(
            children: [
              // Hours (01..12)
              Expanded(
                child: ListWheelScrollView.useDelegate(
                  controller: hourController,
                  itemExtent: 48,
                  physics: const FixedExtentScrollPhysics(),
                  perspective: 0.002,
                  onSelectedItemChanged: (idx) => onHour12Changed(idx + 1),
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 12,
                    builder: (context, idx) {
                      final value = idx + 1;
                      final selected = value == hour12;
                      return Center(
                        child: Text(
                          value.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: selected ? 32 : 22,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? AppColors.accent
                                : AppColors.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const Text(
                ':',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
              // Minutes (00..59)
              Expanded(
                child: ListWheelScrollView.useDelegate(
                  controller: minuteController,
                  itemExtent: 48,
                  physics: const FixedExtentScrollPhysics(),
                  perspective: 0.002,
                  onSelectedItemChanged: onMinuteChanged,
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 60,
                    builder: (context, idx) {
                      final selected = idx == minute;
                      return Center(
                        child: Text(
                          idx.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: selected ? 32 : 22,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? AppColors.accent
                                : AppColors.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              // AM / PM
              Expanded(
                child: ListWheelScrollView.useDelegate(
                  controller: periodController,
                  itemExtent: 48,
                  physics: const FixedExtentScrollPhysics(),
                  perspective: 0.002,
                  onSelectedItemChanged: (idx) => onPeriodChanged(idx == 1),
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 2,
                    builder: (context, idx) {
                      final label = idx == 0 ? 'AM' : 'PM';
                      final selected = (idx == 1) == isPm;
                      return Center(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: selected ? 18 : 16,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w500,
                            color: selected
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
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
      borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      child: AnimatedContainer(
        duration: AppSpacing.fastDuration,
        height: AppSpacing.minTouchTarget,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryContainer
              : AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          border: Border.all(
            color: selected
                ? AppColors.accent.withValues(alpha: 0.4)
                : AppColors.borderSubtle,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: selected
                      ? AppColors.onPrimaryContainer
                      : AppColors.textPrimary,
                ),
          ),
        ),
      ),
    );
  }
}

class _SettingToggleRow extends StatelessWidget {
  const _SettingToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        AppSwitch(
          value: value,
          semanticLabel: title,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
