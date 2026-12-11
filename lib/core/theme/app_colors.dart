import 'package:material_ui/material_ui.dart';

/// Stitch "Minimal Dark Alarm App UI" color tokens (OLED dark-first).
abstract final class AppColors {
  static const Color background = Color(0xFF121212); // surface
  static const Color surfaceDim = Color(0xFF0D0D0D); // modal backdrop
  static const Color surfaceContainerLow = Color(0xFF181818); // inactive card / wheel
  static const Color surface = Color(0xFF1E1E1E); // surface-container
  static const Color surfaceElevated = Color(0xFF28282A); // surface-container-high
  static const Color surfacePressed = Color(0xFF313030);
  static const Color borderSubtle = Color(0xFF313030); // outline-variant
  static const Color outline = Color(0xFF6E6D6D); // outline

  static const Color textPrimary = Color(0xFFF5F5F7); // on-surface
  static const Color textSecondary = Color(0xFFA1A1A6); // on-surface-variant
  static const Color textMuted = Color(0xFF6E6D6D);

  static const Color accent = Color(0xFFFFB347); // warm-amber
  static const Color accentSubtle = Color(0x26FFB347);
  static const Color primaryContainer = Color(0xFF462A00);
  static const Color onPrimaryContainer = Color(0xFFFFDDB6);
  static const Color onAccent = Color(0xFF121212);

  static const Color error = Color(0xFFFF6B6B);
  static const Color errorSubtle = Color(0x26FF6B6B);
  static const Color success = Color(0xFF4CD964);
  static const Color successSubtle = Color(0x264CD964);

  /// Warm fill light used around the camera preview in dark-room lighting.
  static const Color warmFillLight = Color(0xFFFFF1D6);
}
