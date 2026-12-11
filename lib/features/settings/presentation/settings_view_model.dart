import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/native_alarm_channel.dart';
import '../domain/app_settings.dart';
import 'settings_providers.dart';

/// ViewModel for app settings and alarm reliability checks.
class SettingsViewModel extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    return ref.watch(settingsRepositoryProvider).load();
  }

  Future<void> setOnboardingCompleted(bool value) async {
    final current = state.value ?? const AppSettings();
    final next = current.copyWith(onboardingCompleted: value);
    state = AsyncData(next);
    await ref.read(settingsRepositoryProvider).save(next);
  }

  Future<DateTime> scheduleTestAlarmInOneMinute() async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    return bridge.scheduleTestAlarm(delaySeconds: 60);
  }
}
