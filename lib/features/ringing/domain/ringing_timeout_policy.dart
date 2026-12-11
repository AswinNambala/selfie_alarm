/// Pure Dart policy for the 5-minute alarm ringing auto-stop timeout.
abstract final class RingingTimeoutPolicy {
  static const Duration maxRingDuration = Duration(minutes: 5);

  static bool hasTimedOut({
    required DateTime startedAt,
    required DateTime now,
  }) {
    return now.difference(startedAt) >= maxRingDuration;
  }

  static Duration remaining({
    required DateTime startedAt,
    required DateTime now,
  }) {
    final elapsed = now.difference(startedAt);
    final left = maxRingDuration - elapsed;
    return left.isNegative ? Duration.zero : left;
  }
}
