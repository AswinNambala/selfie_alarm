# Selfie Alarm

An Android-only alarm clock where alarms can only be turned off by passing **one live-camera selfie challenge**. There is **no snooze**. All face processing runs on-device, and every captured photo stays in the app cache folder and is deleted immediately.

## Key Features
- **5 Selfie Challenges** (one random enabled challenge per alarm; same challenge repeats on retries; never repeats the previous alarm's challenge when >1 is enabled):
  1. Smile (both eyes open)
  2. Turn head left (both eyes open)
  3. Turn head right (both eyes open)
  4. Close left eye (right eye open)
  5. Close right eye (left eye open)
- **Native Android Alarm Engine (Kotlin)**:
  - `AlarmManager.setAlarmClock()` (Doze-exempt) with `SharedPreferences` JSON mirror for boot/time/timezone rescheduling without Dart alive.
  - Foreground `AlarmRingService` (`mediaPlayback`) playing on `AudioAttributes.USAGE_ALARM` with looping, optional gradual volume ramp, vibration, partial `WakeLock`, full-screen-intent notification, and **5-minute auto-stop** with a `"Missed alarm"` notification.
  - Lock-screen `RingActivity` (`setShowWhenLocked`, `setTurnScreenOn`, API 26 fallback) with `requestDismissKeyguard` handoff to the live camera challenge.
- **On-Device Adaptive Validation**:
  - `ChallengeValidator` + `ValidationConfig` with 3 lighting profiles (`bright`, `dim`, `dark`) derived from Y-plane luminance and early-morning (00:00–05:00) nudging.
  - Dark-room warm fill-light frame (`#FFF1D6`) + automatic max screen brightness boost, restored on exit.
  - Live preview throttled (~12 fps) -> 0.7s hold -> still capture -> re-validate still -> immediate photo deletion.
  - 20-second attempt timer; **Emergency Off** (hold 2 seconds to confirm) unlocks only after 2 failed attempts and logs the dismissal.
- **MVVM Feature-First Architecture**:
  - `flutter_riverpod` (`Notifier` / `AsyncNotifier` ViewModels, immutable hand-written state with `copyWith`).
  - `go_router`, `drift` (SQLite), offline bundled `Inter` font, dark-only Material 3 design system (`#121212` / `#1E1E1E` / `#F5F5F7` / `#FFB347`).

## Setup & Build (Windows -> Physical Android Device)
1. **Prerequisites**:
   - Flutter SDK (Dart 3.x) & Android SDK (minSdk 26 / Android 8.0+).
   - Enable USB Debugging on your Android phone and connect via USB (`adb devices`).
2. **Install dependencies & generate Drift code**:
   ```bash
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   ```
3. **Run static analysis & unit/widget tests**:
   ```bash
   flutter analyze
   flutter test
   ```
4. **Run on physical Android device**:
   ```bash
   flutter run -d <device_id>
   ```
5. **Calibrate Front-Camera Mirroring (if needed)**:
   - Open **Settings → Debug calibration overlay** (or long-press the challenge instruction banner on the camera screen).
   - Verify `mirrorHeadYaw` and `swapEyes` match your device's front camera sensor orientation while turning left/right and winking.

---

## Manual QA Checklist

### Core Alarm & Lock-Screen Reliability
- [ ] **Phone locked (PIN / fingerprint / face unlock)**: Schedule a 1-minute test alarm from Settings, lock the phone, wait for the alarm to fire. Verify full-screen `RingActivity` appears over the lock screen, sound plays on the ALARM stream, and vibration runs. Tap **Take selfie**, verify system keyguard dismiss prompt appears while alarm keeps ringing, and camera challenge opens in the same flow.
- [ ] **App swiped away from Recents**: Set an alarm 2 minutes ahead, swipe Selfie Alarm away from Recents, lock the phone. Confirm the alarm still fires on time via native `AlarmReceiver` -> `AlarmRingService`.
- [ ] **Battery saver on**: Enable Android Battery Saver and confirm a scheduled alarm still rings on time.
- [ ] **After device reboot**: Enable a future alarm, reboot the phone, wait 30 seconds after unlock, and run `adb shell dumpsys alarm | findstr selfie_alarm` to confirm `BootReceiver` rescheduled it.
- [ ] **Doze mode**:
  ```bash
  adb shell dumpsys battery unplug
  adb shell dumpsys deviceidle force-idle
  adb shell dumpsys alarm | findstr selfie_alarm
  ```
  Confirm `setAlarmClock` fires through Doze. Restore battery state with `adb shell dumpsys battery reset`.
- [ ] **5-minute auto-stop & Missed alarm**: Let a test alarm ring unanswered for 5 minutes. Confirm audio, vibration, and wake lock stop automatically and a **"Missed alarm"** notification is posted.

### Challenge, Lighting & Privacy
- [ ] **Dark room**: Test in a pitch-black room. Confirm light profile switches to `dark`, screen brightness raises to max, warm white frame appears around preview, pose passes with relaxed thresholds (still requiring 1 face + requested pose), and brightness restores immediately on exit.
- [ ] **Glasses**: Test Smile, Turn Left, Turn Right, and both Winks while wearing glasses in bright and dim light.
- [ ] **Attempts & Emergency Off**: Intentionally fail twice (e.g., look away or let 20s timer expire). Confirm **Emergency Off** is hidden on initial ring and after 1 failure, appears only after 2 failures, and requires holding for 2 full seconds to stop the alarm.
- [ ] **Photo privacy**: After both failed and passed attempts, verify no photos appear in the device Gallery / DCIM and `selfie_challenge_tmp` inside app cache is empty.

### OS & Manufacturer Coverage
- [ ] **Android 13 / 14 / 15**: Verify Onboarding prompts cleanly for `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM`, and `USE_FULL_SCREEN_INTENT` (Android 14+).
- [ ] **Aggressive-OEM phone (Xiaomi / Oppo / Vivo / Samsung)**: Follow the in-app OEM Battery Tips on the Onboarding screen, lock the phone for 15+ minutes, and verify the alarm fires reliably.
