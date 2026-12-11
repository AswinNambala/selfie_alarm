import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/shared_prefs_settings_repository.dart';
import '../domain/app_settings.dart';
import '../domain/settings_repository.dart';
import 'settings_view_model.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return const SharedPrefsSettingsRepository();
});

final settingsViewModelProvider =
    AsyncNotifierProvider<SettingsViewModel, AppSettings>(
  SettingsViewModel.new,
);
