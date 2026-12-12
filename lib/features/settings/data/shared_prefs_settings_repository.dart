import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

/// SharedPreferences implementation of [SettingsRepository].
class SharedPrefsSettingsRepository implements SettingsRepository {
  const SharedPrefsSettingsRepository();

  static const _kOnboardingCompleted = 'settings_onboarding_completed';
  static const _kDefaultSoundUri = 'settings_default_sound_uri';
  static const _kDefaultSoundTitle = 'settings_default_sound_title';

  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return AppSettings(
      onboardingCompleted: prefs.getBool(_kOnboardingCompleted) ?? false,
      defaultSoundUri: prefs.getString(_kDefaultSoundUri),
      defaultSoundTitle: prefs.getString(_kDefaultSoundTitle),
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingCompleted, settings.onboardingCompleted);
    if (settings.defaultSoundUri == null) {
      await prefs.remove(_kDefaultSoundUri);
      await prefs.remove(_kDefaultSoundTitle);
    } else {
      await prefs.setString(_kDefaultSoundUri, settings.defaultSoundUri!);
      if (settings.defaultSoundTitle != null) {
        await prefs.setString(
          _kDefaultSoundTitle,
          settings.defaultSoundTitle!,
        );
      }
    }
  }
}
