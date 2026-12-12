import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/platform/native_alarm_channel.dart';
import '../domain/app_settings.dart';
import 'settings_providers.dart';

/// ViewModel for app settings, default ringtone, and alarm reliability checks.
class SettingsViewModel extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final loaded = await ref.watch(settingsRepositoryProvider).load();
    // Keep native mirror in sync with persisted global default ringtone.
    try {
      await ref
          .read(nativeAlarmBridgeProvider)
          .setDefaultRingtone(loaded.defaultSoundUri);
    } catch (_) {}
    return loaded;
  }

  Future<void> setOnboardingCompleted(bool value) async {
    final current = state.value ?? const AppSettings();
    await _persist(current.copyWith(onboardingCompleted: value));
  }

  /// Opens Android system ringtone picker for the global default ringtone.
  /// Does not affect alarms that already have their own custom ringtone set.
  Future<PickedRingtone?> pickDefaultSystemRingtone() async {
    final current = state.value ?? const AppSettings();
    final bridge = ref.read(nativeAlarmBridgeProvider);
    final picked = await bridge.pickSystemRingtone(
      currentUri: current.defaultSoundUri,
    );
    if (picked == null) return null;
    await _saveDefaultRingtone(uri: picked.uri, title: picked.title);
    return picked;
  }

  /// Opens Android storage audio picker for the global default ringtone.
  /// Does not affect alarms that already have their own custom ringtone set.
  Future<PickedRingtone?> pickDefaultAudioFile() async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    final picked = await bridge.pickAudioFile();
    if (picked == null) return null;
    await _saveDefaultRingtone(uri: picked.uri, title: picked.title);
    return picked;
  }

  /// Resets the global default ringtone back to the Android system alarm tone.
  Future<void> resetDefaultRingtone() async {
    final current = state.value ?? const AppSettings();
    await ref.read(nativeAlarmBridgeProvider).setDefaultRingtone(null);
    await _persist(current.copyWith(clearDefaultSound: true));
  }

  Future<void> _saveDefaultRingtone({
    required String uri,
    required String title,
  }) async {
    final current = state.value ?? const AppSettings();
    await ref.read(nativeAlarmBridgeProvider).setDefaultRingtone(uri);
    await _persist(
      current.copyWith(defaultSoundUri: uri, defaultSoundTitle: title),
    );
  }

  Future<DateTime> scheduleTestAlarmInOneMinute() async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    return bridge.scheduleTestAlarm(delaySeconds: 60);
  }

  Future<void> _persist(AppSettings next) async {
    state = AsyncData(next);
    await ref.read(settingsRepositoryProvider).save(next);
  }
}
