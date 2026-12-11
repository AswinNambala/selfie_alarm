import 'package:material_ui/material_ui.dart';

/// Design color tokens for the low-light dark theme.
abstract final class AppColors {
  static const Color background = Color(0xFF121212);
  static const Color surface = Color(0xFF1E1E1E);
  static const Color surfaceElevated = Color(0xFF262626);
  static const Color surfacePressed = Color(0xFF2D2D30);
  static const Color borderSubtle = Color(0xFF2C2C2E);

  static const Color textPrimary = Color(0xFFF5F5F7);
  static const Color textSecondary = Color(0xFFA1A1A6);
  static const Color textMuted = Color(0xFF6E6E73);

  static const Color accent = Color(0xFFFFB347);
  static const Color accentSubtle = Color(0x29FFB347);
  static const Color onAccent = Color(0xFF121212);

  static const Color error = Color(0xFFFF6B6B);
  static const Color errorSubtle = Color(0x29FF6B6B);
  static const Color success = Color(0xFF4CD964);
  static const Color successSubtle = Color(0x294CD964);

  /// Warm fill light used around the camera preview in dark-room lighting.
  static const Color warmFillLight = Color(0xFFFFF1D6);
}
