import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';

/// SharedPreferences implementation of [SettingsRepository].
class SharedPrefsSettingsRepository implements SettingsRepository {
  const SharedPrefsSettingsRepository();

  static const _kOnboardingCompleted = 'settings_onboarding_completed';

  @override
  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    return AppSettings(
      onboardingCompleted: prefs.getBool(_kOnboardingCompleted) ?? false,
    );
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kOnboardingCompleted, settings.onboardingCompleted);
  }
}
