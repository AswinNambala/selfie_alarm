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
  });
}
