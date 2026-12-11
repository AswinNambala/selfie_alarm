import 'app_settings.dart';

/// Persistence contract for user settings.
abstract class SettingsRepository {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}
