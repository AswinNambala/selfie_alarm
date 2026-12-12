import 'package:flutter/foundation.dart';

/// Immutable app settings persisted across sessions.
@immutable
class AppSettings {
  const AppSettings({
    this.onboardingCompleted = false,
    this.defaultSoundUri,
    this.defaultSoundTitle,
  });

  final bool onboardingCompleted;

  /// Global default alarm ringtone URI applied to alarms without a custom ringtone.
  final String? defaultSoundUri;

  /// Human-readable display name for [defaultSoundUri].
  final String? defaultSoundTitle;

  String get displayDefaultRingtone =>
      (defaultSoundTitle != null && defaultSoundTitle!.isNotEmpty)
          ? defaultSoundTitle!
          : 'System default alarm';

  AppSettings copyWith({
    bool? onboardingCompleted,
    String? defaultSoundUri,
    String? defaultSoundTitle,
    bool clearDefaultSound = false,
  }) {
    return AppSettings(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      defaultSoundUri:
          clearDefaultSound ? null : (defaultSoundUri ?? this.defaultSoundUri),
      defaultSoundTitle: clearDefaultSound
          ? null
          : (defaultSoundTitle ?? this.defaultSoundTitle),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.onboardingCompleted == onboardingCompleted &&
        other.defaultSoundUri == defaultSoundUri &&
        other.defaultSoundTitle == defaultSoundTitle;
  }

  @override
  int get hashCode =>
      Object.hash(onboardingCompleted, defaultSoundUri, defaultSoundTitle);
}
