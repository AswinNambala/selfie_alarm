import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/features/challenge/domain/light_profile.dart';

void main() {
  group('LuminanceAnalyzer', () {
    test('samples Y-plane luminance accurately', () {
      final darkPlane = Uint8List.fromList(List.filled(128, 20));
      final brightPlane = Uint8List.fromList(List.filled(128, 180));

      expect(LuminanceAnalyzer.averageLuminance(darkPlane), 20.0);
      expect(LuminanceAnalyzer.averageLuminance(brightPlane), 180.0);
      expect(LuminanceAnalyzer.averageLuminance(Uint8List(0)), 0.0);
    });

    test('classifies bright, dim, and dark profiles with early-morning nudge',
        () {
      final noon = DateTime(2026, 5, 11, 12, 0);
      final threeAm = DateTime(2026, 5, 11, 3, 0);

      expect(LuminanceAnalyzer.classify(120, alarmTime: noon), LightProfile.bright);
      expect(LuminanceAnalyzer.classify(70, alarmTime: noon), LightProfile.dim);
      expect(LuminanceAnalyzer.classify(30, alarmTime: noon), LightProfile.dark);

      // Early morning (00:00–05:00) nudges borderline dim toward dark and 110 toward dim.
      expect(LuminanceAnalyzer.classify(55, alarmTime: threeAm), LightProfile.dark);
      expect(LuminanceAnalyzer.classify(110, alarmTime: threeAm), LightProfile.dim);
      expect(LuminanceAnalyzer.initialProfileForTime(threeAm), LightProfile.dark);
    });
  });
}
