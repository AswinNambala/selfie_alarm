import 'package:shared_preferences/shared_preferences.dart';

import '../../challenge/domain/challenge_type.dart';
import '../../challenge/domain/validation_config.dart';
import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

/// SharedPreferences implementation of [SettingsRepository].
class SharedPrefsSettingsRepository implements SettingsRepository {
  const SharedPrefsSettingsRepository();

  static const _kEnabledChallenges = 'settings_enabled_challenges';
  static const _kSensitivity = 'settings_sensitivity';
  static const _kOnboardingCompleted = 'settings_onboarding_completed';
  static const _kShowDebugOverlay = 'settings_show_debug_overlay';
  static const _kMirrorHeadYaw = 'settings_mirror_head_yaw';
  static const _kSwapEyes = 'settings_swap_eyes';
  static const _kLastChallenge = 'settings_last_challenge';

  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    // Always reload from disk so RingActivity (a separate Flutter engine)
    // sees challenge toggles saved in MainActivity immediately.
    await prefs.reload();
    final savedIds = prefs.getStringList(_kEnabledChallenges);
    final enabled = savedIds == null
        ? ChallengeType.values.toSet()
        : savedIds
            .map(ChallengeType.fromId)
            .whereType<ChallengeType>()
            .toSet();

    final sensitivityName = prefs.getString(_kSensitivity);
    final sensitivity = ChallengeSensitivity.values.firstWhere(
      (s) => s.name == sensitivityName,
      orElse: () => ChallengeSensitivity.normal,
    );

    return AppSettings(
      enabledChallenges:
          enabled.isEmpty ? ChallengeType.values.toSet() : enabled,
      sensitivity: sensitivity,
      onboardingCompleted: prefs.getBool(_kOnboardingCompleted) ?? false,
      showDebugOverlay: prefs.getBool(_kShowDebugOverlay) ?? false,
      mirrorHeadYaw: prefs.getBool(_kMirrorHeadYaw) ?? true,
      swapEyes: prefs.getBool(_kSwapEyes) ?? true,
      lastChallenge: ChallengeType.fromId(prefs.getString(_kLastChallenge)),
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kEnabledChallenges,
      settings.enabledChallenges.map((c) => c.id).toList(),
    );
    await prefs.setString(_kSensitivity, settings.sensitivity.name);
    await prefs.setBool(_kOnboardingCompleted, settings.onboardingCompleted);
    await prefs.setBool(_kShowDebugOverlay, settings.showDebugOverlay);
    await prefs.setBool(_kMirrorHeadYaw, settings.mirrorHeadYaw);
    await prefs.setBool(_kSwapEyes, settings.swapEyes);
    if (settings.lastChallenge != null) {
      await prefs.setString(_kLastChallenge, settings.lastChallenge!.id);
    }
  }
}
