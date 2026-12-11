import 'package:flutter/foundation.dart';

/// Immutable app settings persisted across sessions.
@immutable
class AppSettings {
  const AppSettings({
    this.onboardingCompleted = false,
  });

  final bool onboardingCompleted;

  AppSettings copyWith({
    bool? onboardingCompleted,
  }) {
    return AppSettings(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.onboardingCompleted == onboardingCompleted;
  }

  @override
  int get hashCode => onboardingCompleted.hashCode;
}
