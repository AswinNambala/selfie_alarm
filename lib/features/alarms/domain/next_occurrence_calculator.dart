import 'alarm.dart';

/// Pure Dart calculator for the next trigger timestamp of an [Alarm].
abstract final class NextOccurrenceCalculator {
  /// Returns the next [DateTime] strictly after [now] when [alarm] should fire.
  static DateTime nextTrigger(Alarm alarm, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final todayCandidate = DateTime(
      reference.year,
      reference.month,
      reference.day,
      alarm.hour,
      alarm.minute,
    );

    if (alarm.repeatDays.isEmpty) {
      if (todayCandidate.isAfter(reference)) {
        return todayCandidate;
      }
      return DateTime(
        reference.year,
        reference.month,
        reference.day + 1,
        alarm.hour,
        alarm.minute,
      );
    }

    for (var offset = 0; offset <= 7; offset++) {
      final candidate = DateTime(
        reference.year,
        reference.month,
        reference.day + offset,
        alarm.hour,
        alarm.minute,
      );
      if (alarm.repeatDays.contains(candidate.weekday) &&
          candidate.isAfter(reference)) {
        return candidate;
      }
    }

    // Defensive fallback (unreachable with valid weekday set 1..7).
    return DateTime(
      reference.year,
      reference.month,
      reference.day + 1,
      alarm.hour,
      alarm.minute,
    );
  }

  /// Formats a concise countdown string such as "in 7h 15m" or "in < 1m".
  static String formatCountdown(DateTime triggerAt, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = triggerAt.difference(reference);
    if (diff.inMinutes < 1) return 'in < 1m';

    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;

    if (days > 0) {
      return hours > 0 ? 'in ${days}d ${hours}h' : 'in ${days}d';
    }
    if (hours > 0) {
      return minutes > 0 ? 'in ${hours}h ${minutes}m' : 'in ${hours}h';
    }
    return 'in ${minutes}m';
  }
}
