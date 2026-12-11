import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/features/alarms/domain/alarm.dart';
import 'package:selfie_alarm/features/alarms/domain/next_occurrence_calculator.dart';

void main() {
  group('NextOccurrenceCalculator', () {
    test('one-shot alarm later today fires today', () {
      final now = DateTime(2026, 5, 11, 6, 30); // Monday
      const alarm = Alarm(hour: 7, minute: 0);

      final next = NextOccurrenceCalculator.nextTrigger(alarm, now: now);
      expect(next, DateTime(2026, 5, 11, 7, 0));
    });

    test('one-shot alarm earlier today or exact same minute fires tomorrow', () {
      final now = DateTime(2026, 5, 11, 7, 0);
      const alarm = Alarm(hour: 7, minute: 0);

      final next = NextOccurrenceCalculator.nextTrigger(alarm, now: now);
      expect(next, DateTime(2026, 5, 12, 7, 0));
    });

    test('repeating alarm on same weekday fires today if still ahead', () {
      final now = DateTime(2026, 5, 11, 6, 0); // Monday (1)
      const alarm = Alarm(hour: 7, minute: 30, repeatDays: {1, 3, 5});

      final next = NextOccurrenceCalculator.nextTrigger(alarm, now: now);
      expect(next, DateTime(2026, 5, 11, 7, 30));
    });

    test('repeating alarm skips to next matching weekday when today passed', () {
      final now = DateTime(2026, 5, 11, 8, 0); // Monday (1)
      const alarm = Alarm(hour: 7, minute: 30, repeatDays: {1, 3, 5});

      final next = NextOccurrenceCalculator.nextTrigger(alarm, now: now);
      expect(next, DateTime(2026, 5, 13, 7, 30)); // Wednesday (3)
    });

    test('repeating alarm wraps across week and year boundaries', () {
      final now = DateTime(2026, 12, 31, 20, 0); // Thursday (4)
      const alarm = Alarm(hour: 6, minute: 45, repeatDays: {1}); // Monday

      final next = NextOccurrenceCalculator.nextTrigger(alarm, now: now);
      expect(next, DateTime(2027, 1, 4, 6, 45));
      expect(next.weekday, DateTime.monday);
    });

    test('bitmask round-trip preserves repeatDays', () {
      const alarm = Alarm(hour: 8, minute: 15, repeatDays: {1, 4, 7});
      final mask = alarm.repeatDaysBitmask;
      expect(Alarm.repeatDaysFromBitmask(mask), {1, 4, 7});
    });

    test('formatCountdown formats minutes, hours, and days cleanly', () {
      final now = DateTime(2026, 5, 11, 6, 0);
      expect(
        NextOccurrenceCalculator.formatCountdown(
          now.add(const Duration(seconds: 30)),
          now: now,
        ),
        'in < 1m',
      );
      expect(
        NextOccurrenceCalculator.formatCountdown(
          now.add(const Duration(minutes: 45)),
          now: now,
        ),
        'in 45m',
      );
      expect(
        NextOccurrenceCalculator.formatCountdown(
          now.add(const Duration(hours: 7, minutes: 15)),
          now: now,
        ),
        'in 7h 15m',
      );
      expect(
        NextOccurrenceCalculator.formatCountdown(
          now.add(const Duration(days: 2, hours: 3)),
          now: now,
        ),
        'in 2d 3h',
      );
    });
  });
}
