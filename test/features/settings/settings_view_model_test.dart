import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/core/platform/native_alarm_channel.dart';
import 'package:selfie_alarm/features/settings/domain/app_settings.dart';
import 'package:selfie_alarm/features/settings/domain/settings_repository.dart';
import 'package:selfie_alarm/features/settings/presentation/settings_providers.dart';

import '../ringing/ringing_view_model_test.dart';

class FakeSettingsRepository implements SettingsRepository {
  FakeSettingsRepository([this._settings = const AppSettings()]);

  AppSettings _settings;
  int saveCount = 0;

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async {
    _settings = settings;
    saveCount++;
  }
}

void main() {
  group('SettingsViewModel', () {
    late FakeSettingsRepository repo;
    late FakeNativeAlarmBridge bridge;
    late ProviderContainer container;

    setUp(() {
      repo = FakeSettingsRepository();
      bridge = FakeNativeAlarmBridge();
      container = ProviderContainer(
        overrides: [
          settingsRepositoryProvider.overrideWithValue(repo),
          nativeAlarmBridgeProvider.overrideWithValue(bridge),
        ],
      );
    });

    tearDown(() => container.dispose());

    test('onboarding completion persists cleanly', () async {
      await container.read(settingsViewModelProvider.future);
      final vm = container.read(settingsViewModelProvider.notifier);

      await vm.setOnboardingCompleted(true);

      final updated = container.read(settingsViewModelProvider).value!;
      expect(updated.onboardingCompleted, isTrue);
      expect(repo.saveCount, 1);
    });

    test('picking global default ringtone persists and syncs to native bridge',
        () async {
      bridge.nextPickedRingtone = const PickedRingtone(
        uri: 'content://media/internal/audio/media/42',
        title: 'Morning Breeze',
      );
      await container.read(settingsViewModelProvider.future);
      final vm = container.read(settingsViewModelProvider.notifier);

      final picked = await vm.pickDefaultSystemRingtone();
      expect(picked?.title, 'Morning Breeze');
      expect(
        bridge.lastDefaultRingtoneUri,
        'content://media/internal/audio/media/42',
      );
      final updated = container.read(settingsViewModelProvider).value!;
      expect(updated.displayDefaultRingtone, 'Morning Breeze');

      await vm.resetDefaultRingtone();
      expect(bridge.lastDefaultRingtoneUri, isNull);
      expect(
        container.read(settingsViewModelProvider).value!.defaultSoundUri,
        isNull,
      );
    });

    test('picking audio file from storage saves persistable URI as default',
        () async {
      bridge.nextPickedAudioFile = const PickedRingtone(
        uri: 'content://com.android.externalstorage.documents/document/song.mp3',
        title: 'song',
      );
      await container.read(settingsViewModelProvider.future);
      final vm = container.read(settingsViewModelProvider.notifier);

      final picked = await vm.pickDefaultAudioFile();
      expect(picked?.title, 'song');
      expect(
        bridge.lastDefaultRingtoneUri,
        'content://com.android.externalstorage.documents/document/song.mp3',
      );
    });
  });
}
