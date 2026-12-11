import 'dart:math';

import 'challenge_type.dart';

/// Picks one random challenge from enabled challenges, avoiding [previous]
/// whenever more than one challenge is enabled.
class ChallengePicker {
  ChallengePicker({Random? random}) : _random = random ?? Random();

  final Random _random;

  ChallengeType pick({
    required Set<ChallengeType> enabledChallenges,
    ChallengeType? previous,
  }) {
    final pool = enabledChallenges.isEmpty
        ? ChallengeType.values.toList()
        : enabledChallenges.toList();

    if (pool.length == 1) {
      return pool.first;
    }

    final filtered = previous != null
        ? pool.where((c) => c != previous).toList()
        : pool;

    final candidates = filtered.isEmpty ? pool : filtered;
    return candidates[_random.nextInt(candidates.length)];
  }
}
