import 'dart:typed_data';

/// Ambient lighting profile used to adapt face validation thresholds and fill light.
enum LightProfile {
  bright,
  dim,
  dark,
}

/// Samples camera Y-plane luminance and classifies it into a [LightProfile].
abstract final class LuminanceAnalyzer {
  static const double brightThreshold = 95.0;
  static const double dimThreshold = 45.0;

  /// Samples every [sampleStep]-th byte of the Y-plane (0..255) to estimate average luminance.
  static double averageLuminance(Uint8List yPlaneBytes, {int sampleStep = 16}) {
    if (yPlaneBytes.isEmpty) return 0;
    final step = sampleStep < 1 ? 1 : sampleStep;
    var sum = 0;
    var count = 0;
    for (var i = 0; i < yPlaneBytes.length; i += step) {
      sum += yPlaneBytes[i];
      count++;
    }
    return count == 0 ? 0 : sum / count;
  }

  /// Classifies [luminance] (0..255) into [LightProfile], optionally nudging
  /// early-morning alarms (00:00–05:00) toward dimmer profiles.
  static LightProfile classify(
    double luminance, {
    DateTime? alarmTime,
  }) {
    final isLateNight = alarmTime != null && alarmTime.hour < 5;

    if (luminance < dimThreshold) {
      return LightProfile.dark;
    }
    if (luminance < brightThreshold) {
      if (isLateNight && luminance < dimThreshold + 15) {
        return LightProfile.dark;
      }
      return LightProfile.dim;
    }
    // Even if initial frame is bright-ish during 00:00–05:00, start gently at dim
    // unless luminance is clearly high (>= 130).
    if (isLateNight && luminance < 130) {
      return LightProfile.dim;
    }
    return LightProfile.bright;
  }

  /// Initial profile before camera frames arrive.
  static LightProfile initialProfileForTime(DateTime time) {
    if (time.hour < 5) return LightProfile.dark;
    if (time.hour < 7 || time.hour >= 21) return LightProfile.dim;
    return LightProfile.bright;
  }
}
