import 'package:flutter/foundation.dart';

/// Immutable domain entity representing a user-configured alarm.
@immutable
class Alarm {
  const Alarm({
    this.id,
    required this.hour,
    required this.minute,
    this.label = '',
    this.isEnabled = true,
    this.repeatDays = const <int>{},
    this.soundUri,
    this.vibrate = true,
    this.gradualVolume = true,
    this.createdAt,
    this.updatedAt,
  })  : assert(hour >= 0 && hour <= 23),
        assert(minute >= 0 && minute <= 59);

  final int? id;
  final int hour;
  final int minute;
  final String label;
  final bool isEnabled;

  /// ISO weekday numbers: 1 = Monday .. 7 = Sunday. Empty means one-shot.
  final Set<int> repeatDays;

  /// Optional platform ringtone URI; null means system default alarm sound.
  final String? soundUri;
  final bool vibrate;
  final bool gradualVolume;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isRepeating => repeatDays.isNotEmpty;

  String get formattedTime {
    final hh = hour.toString().padLeft(2, '0');
    final mm = minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  /// Bitmask representation for persistence and Android sync (bit 0 = Mon .. bit 6 = Sun).
  int get repeatDaysBitmask {
    var mask = 0;
    for (final day in repeatDays) {
      if (day >= 1 && day <= 7) {
        mask |= 1 << (day - 1);
      }
    }
    return mask;
  }

  static Set<int> repeatDaysFromBitmask(int mask) {
    final days = <int>{};
    for (var day = 1; day <= 7; day++) {
      if ((mask & (1 << (day - 1))) != 0) {
        days.add(day);
      }
    }
    return days;
  }

  String get repeatSummary {
    if (repeatDays.isEmpty) return 'Once';
    if (repeatDays.length == 7) return 'Every day';
    const weekdays = {1, 2, 3, 4, 5};
    const weekends = {6, 7};
    if (setEquals(repeatDays, weekdays)) return 'Weekdays';
    if (setEquals(repeatDays, weekends)) return 'Weekends';
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    final sorted = repeatDays.toList()..sort();
    return sorted.map((d) => names[d]!).join(', ');
  }

  Alarm copyWith({
    int? id,
    int? hour,
    int? minute,
    String? label,
    bool? isEnabled,
    Set<int>? repeatDays,
    String? soundUri,
    bool clearSoundUri = false,
    bool? vibrate,
    bool? gradualVolume,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Alarm(
      id: id ?? this.id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      isEnabled: isEnabled ?? this.isEnabled,
      repeatDays: repeatDays ?? this.repeatDays,
      soundUri: clearSoundUri ? null : (soundUri ?? this.soundUri),
      vibrate: vibrate ?? this.vibrate,
      gradualVolume: gradualVolume ?? this.gradualVolume,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Alarm &&
        other.id == id &&
        other.hour == hour &&
        other.minute == minute &&
        other.label == label &&
        other.isEnabled == isEnabled &&
        setEquals(other.repeatDays, repeatDays) &&
        other.soundUri == soundUri &&
        other.vibrate == vibrate &&
        other.gradualVolume == gradualVolume;
  }

  @override
  int get hashCode => Object.hash(
        id,
        hour,
        minute,
        label,
        isEnabled,
        repeatDaysBitmask,
        soundUri,
        vibrate,
        gradualVolume,
      );
}
