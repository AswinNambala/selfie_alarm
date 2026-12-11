# Selfie Alarm

An Android-only alarm clock where alarms can only be dismissed by completing a live-camera selfie challenge (Smile, Turn Head Left/Right, or Left/Right Eye Wink). No snooze. All face processing runs on-device, and captured photos are stored only in app cache and deleted immediately.

## Architecture
- **Pattern:** MVVM, feature-first (`lib/core`, `lib/features/{alarms,ringing,challenge,settings,onboarding}`)
- **State Management:** `flutter_riverpod` (`Notifier` / `AsyncNotifier`)
- **Navigation:** `go_router`
- **Persistence:** `drift` (SQLite) + Android `SharedPreferences` mirror for native boot rescheduling
- **Native Alarm Engine:** Android Kotlin (`AlarmManager.setAlarmClock`, foreground `AlarmRingService`, lock-screen `RingActivity`)

## Setup
1. Ensure Flutter SDK and Android SDK (API 26+) are installed.
2. Run `flutter pub get`.
3. Run `dart run build_runner build --delete-conflicting-outputs`.
4. Run `flutter analyze` and `flutter test`.
