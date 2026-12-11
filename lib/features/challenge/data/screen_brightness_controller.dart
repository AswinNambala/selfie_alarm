import 'package:screen_brightness/screen_brightness.dart';

/// Controls temporary screen brightness boost for dark-room fill light.
abstract class FillLightBrightnessController {
  Future<void> setMaxBrightness();
  Future<void> restoreBrightness();
}

class ScreenBrightnessFillLightController
    implements FillLightBrightnessController {
  ScreenBrightnessFillLightController([ScreenBrightness? instance])
      : _brightness = instance ?? ScreenBrightness.instance;

  final ScreenBrightness _brightness;
  bool _boosted = false;

  @override
  Future<void> setMaxBrightness() async {
    if (_boosted) return;
    try {
      await _brightness.setApplicationScreenBrightness(1.0);
      _boosted = true;
    } catch (_) {
      // Ignore on unsupported platforms/tests.
    }
  }

  @override
  Future<void> restoreBrightness() async {
    if (!_boosted) return;
    _boosted = false;
    try {
      await _brightness.resetApplicationScreenBrightness();
    } catch (_) {
      // Ignore on unsupported platforms/tests.
    }
  }
}
