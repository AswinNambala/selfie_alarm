import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/domain/app_settings.dart';
import '../../settings/presentation/settings_providers.dart';
import '../data/screen_brightness_controller.dart';
import '../domain/challenge_validator.dart';
import '../domain/validation_config.dart';
import 'challenge_view_model.dart';

final challengeValidatorProvider = Provider<ChallengeValidator>((ref) {
  return const ChallengeValidator();
});

final validationConfigProvider = Provider<ValidationConfig>((ref) {
  final settings =
      ref.watch(settingsViewModelProvider).value ?? const AppSettings();
  return settings.toValidationConfig();
});

final fillLightBrightnessControllerProvider =
    Provider<FillLightBrightnessController>((ref) {
  return ScreenBrightnessFillLightController();
});

final challengeViewModelProvider =
    NotifierProvider<ChallengeViewModel, ChallengeState>(
  ChallengeViewModel.new,
);
