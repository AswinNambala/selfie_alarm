import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/core/platform/native_alarm_channel.dart';
import 'package:selfie_alarm/features/challenge/domain/challenge_type.dart';
import 'package:selfie_alarm/features/challenge/domain/validation_config.dart';
import 'package:selfie_alarm/features/challenge/presentation/challenge_providers.dart';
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

    test('prevents disabling the last remaining enabled challenge', () async {
      await container.read(settingsViewModelProvider.future);
      final vm = container.read(settingsViewModelProvider.notifier);

      // Disable 4 of the 5 challenges.
      expect(await vm.toggleChallenge(ChallengeType.turnHeadLeft), isTrue);
      expect(await vm.toggleChallenge(ChallengeType.turnHeadRight), isTrue);
      expect(await vm.toggleChallenge(ChallengeType.winkLeftEye), isTrue);
      expect(await vm.toggleChallenge(ChallengeType.winkRightEye), isTrue);

      // Attempting to disable the last one (smile) must return false and keep it enabled.
      expect(await vm.toggleChallenge(ChallengeType.smile), isFalse);
      final current = container.read(settingsViewModelProvider).value!;
      expect(current.enabledChallenges, {ChallengeType.smile});
    });

    test('sensitivity change updates validationConfigProvider', () async {
      await container.read(settingsViewModelProvider.future);
      final vm = container.read(settingsViewModelProvider.notifier);

      final normalConfig = container.read(validationConfigProvider);
      await vm.setSensitivity(ChallengeSensitivity.strict);
      final strictConfig = container.read(validationConfigProvider);

      expect(
        strictConfig.bright.smileMinProb,
        greaterThan(normalConfig.bright.smileMinProb),
      );
      expect(repo.saveCount, 1);
    });

    test('onboarding and debug overlay flags persist cleanly', () async {
      await container.read(settingsViewModelProvider.future);
      final vm = container.read(settingsViewModelProvider.notifier);

      await vm.setOnboardingCompleted(true);
      await vm.setShowDebugOverlay(true);

      final updated = container.read(settingsViewModelProvider).value!;
      expect(updated.onboardingCompleted, isTrue);
      expect(updated.showDebugOverlay, isTrue);
      expect(container.read(validationConfigProvider).showDebugOverlay, isTrue);
    });
  });
}
