import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/native_alarm_channel.dart';
import '../../challenge/domain/challenge_type.dart';
import '../../challenge/domain/validation_config.dart';
import '../domain/app_settings.dart';
import 'settings_providers.dart';

/// ViewModel for user settings and reliability checks.
class SettingsViewModel extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    return ref.watch(settingsRepositoryProvider).load();
  }

  /// Toggles a challenge on/off. Enforces that at least ONE challenge stays enabled.
  /// Returns false if toggling off was prevented because it is the last enabled challenge.
  Future<bool> toggleChallenge(ChallengeType challenge) async {
    final current = state.value ?? const AppSettings();
    final updatedSet = Set<ChallengeType>.from(current.enabledChallenges);

    if (updatedSet.contains(challenge)) {
      if (updatedSet.length <= 1) {
        return false;
      }
      updatedSet.remove(challenge);
    } else {
      updatedSet.add(challenge);
    }

    await _update(current.copyWith(enabledChallenges: updatedSet));
    return true;
  }

  Future<void> setSensitivity(ChallengeSensitivity sensitivity) async {
    final current = state.value ?? const AppSettings();
    await _update(current.copyWith(sensitivity: sensitivity));
  }

  Future<void> setShowDebugOverlay(bool value) async {
    final current = state.value ?? const AppSettings();
    await _update(current.copyWith(showDebugOverlay: value));
  }

  Future<void> setOnboardingCompleted(bool value) async {
    final current = state.value ?? const AppSettings();
    await _update(current.copyWith(onboardingCompleted: value));
  }

  Future<void> recordLastChallenge(ChallengeType challenge) async {
    final current = state.value ?? const AppSettings();
    await _update(current.copyWith(lastChallenge: challenge));
  }

  Future<DateTime> scheduleTestAlarmInOneMinute() async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    return bridge.scheduleTestAlarm(delaySeconds: 60);
  }

  Future<void> _update(AppSettings next) async {
    state = AsyncData(next);
    await ref.read(settingsRepositoryProvider).save(next);
  }
}
