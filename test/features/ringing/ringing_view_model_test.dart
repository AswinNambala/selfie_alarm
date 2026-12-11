import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/core/platform/native_alarm_channel.dart';
import 'package:selfie_alarm/core/utils/photo_cache_cleaner.dart';
import 'package:selfie_alarm/features/alarms/domain/alarm.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_providers.dart';
import 'package:selfie_alarm/features/challenge/domain/challenge_picker.dart';
import 'package:selfie_alarm/features/challenge/domain/challenge_type.dart';
import 'package:selfie_alarm/features/ringing/domain/ringing_timeout_policy.dart';
import 'package:selfie_alarm/features/ringing/presentation/ringing_providers.dart';
import 'package:selfie_alarm/features/ringing/presentation/ringing_view_model.dart';
import 'package:selfie_alarm/features/settings/domain/app_settings.dart';
import 'package:selfie_alarm/features/settings/presentation/settings_providers.dart';

import '../alarms/fake_alarm_repository.dart';
import '../settings/settings_view_model_test.dart';

class FakeNativeAlarmBridge implements NativeAlarmBridge {
  PendingRingingAlarm? pendingAlarm;
  bool keyguardDismissResult = true;
  final List<({int alarmId, String reason})> stoppedCalls = [];

  @override
  Future<bool> scheduleAlarm(Alarm alarm, DateTime triggerAt) async => true;

  @override
  Future<void> cancelAlarm(int alarmId) async {}

  @override
  Future<DateTime> scheduleTestAlarm({int delaySeconds = 60}) async =>
      DateTime.now().add(Duration(seconds: delaySeconds));

  @override
  Future<void> stopRinging({
    required int alarmId,
    required String reason,
  }) async {
    stoppedCalls.add((alarmId: alarmId, reason: reason));
  }

  @override
  Future<PendingRingingAlarm?> getPendingRingingAlarm() async => pendingAlarm;

  @override
  Future<bool> requestDismissKeyguard() async => keyguardDismissResult;

  @override
  Future<bool> canScheduleExactAlarms() async => true;

  @override
  Future<void> openExactAlarmSettings() async {}

  @override
  Future<void> openBatterySettings() async {}

  @override
  Future<bool> isIgnoringBatteryOptimizations() async => true;

  @override
  Future<bool> canUseFullScreenIntent() async => true;

  @override
  Future<void> openFullScreenIntentSettings() async {}
}

class FakePhotoCacheStore implements PhotoCacheStore {
  int clearAllCalls = 0;
  final List<String> deletedFiles = [];

  @override
  Future<Directory> getChallengeCacheDir() async => Directory.systemTemp;

  @override
  Future<void> deleteFile(String? path) async {
    if (path != null) deletedFiles.add(path);
  }

  @override
  Future<void> clearAll() async {
    clearAllCalls++;
  }
}

void main() {
  group('RingingTimeoutPolicy', () {
    test('detects 5-minute timeout accurately', () {
      final start = DateTime(2026, 5, 11, 7, 0, 0);
      expect(
        RingingTimeoutPolicy.hasTimedOut(
          startedAt: start,
          now: start.add(const Duration(minutes: 4, seconds: 59)),
        ),
        isFalse,
      );
      expect(
        RingingTimeoutPolicy.hasTimedOut(
          startedAt: start,
          now: start.add(const Duration(minutes: 5)),
        ),
        isTrue,
      );
      expect(
        RingingTimeoutPolicy.remaining(
          startedAt: start,
          now: start.add(const Duration(minutes: 2)),
        ),
        const Duration(minutes: 3),
      );
    });
  });

  group('ChallengePicker', () {
    test('never repeats previous challenge when more than one is enabled', () {
      final picker = ChallengePicker(random: Random(7));
      const enabled = {ChallengeType.smile, ChallengeType.turnHeadLeft};
      for (var i = 0; i < 20; i++) {
        final next = picker.pick(
          enabledChallenges: enabled,
          previous: ChallengeType.smile,
        );
        expect(next, ChallengeType.turnHeadLeft);
      }
    });

    test('returns the sole enabled challenge even if it was previous', () {
      final picker = ChallengePicker(random: Random(1));
      final next = picker.pick(
        enabledChallenges: const {ChallengeType.turnHeadLeft},
        previous: ChallengeType.turnHeadLeft,
      );
      expect(next, ChallengeType.turnHeadLeft);
    });
  });

  group('RingingViewModel', () {
    late FakeAlarmRepository repo;
    late FakeAlarmSchedulerPort scheduler;
    late FakeNativeAlarmBridge bridge;
    late FakePhotoCacheStore cacheStore;
    late FakeSettingsRepository settingsRepo;
    late ProviderContainer container;

    setUp(() {
      repo = FakeAlarmRepository([
        const Alarm(id: 10, hour: 7, minute: 0, label: 'Work', isEnabled: true),
        const Alarm(
          id: 11,
          hour: 8,
          minute: 0,
          label: 'Repeating',
          isEnabled: true,
          repeatDays: {1, 2, 3, 4, 5},
        ),
      ]);
      scheduler = FakeAlarmSchedulerPort();
      bridge = FakeNativeAlarmBridge();
      cacheStore = FakePhotoCacheStore();
      settingsRepo = FakeSettingsRepository();
      container = ProviderContainer(
        overrides: [
          alarmRepositoryProvider.overrideWithValue(repo),
          alarmSchedulerPortProvider.overrideWithValue(scheduler),
          nativeAlarmBridgeProvider.overrideWithValue(bridge),
          photoCacheStoreProvider.overrideWithValue(cacheStore),
          settingsRepositoryProvider.overrideWithValue(settingsRepo),
          challengePickerProvider
              .overrideWithValue(ChallengePicker(random: Random(42))),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await repo.dispose();
    });

    test('attempt counter gates Emergency Off until 2 failed attempts',
        () async {
      final now = DateTime(2026, 5, 11, 7, 0);
      bridge.pendingAlarm = PendingRingingAlarm(
        id: 10,
        hour: 7,
        minute: 0,
        label: 'Work',
        repeatDaysBitmask: 0,
        startedAtMillis: now.millisecondsSinceEpoch,
      );

      final vm = container.read(ringingViewModelProvider.notifier);
      await vm.initialize(now: now);
      final assignedChallenge =
          container.read(ringingViewModelProvider).challenge;

      expect(container.read(ringingViewModelProvider).showEmergencyOff, isFalse);

      vm.recordFailedAttempt('No smile detected');
      expect(container.read(ringingViewModelProvider).failedAttempts, 1);
      expect(container.read(ringingViewModelProvider).showEmergencyOff, isFalse);
      // Same challenge repeats on retry.
      expect(
        container.read(ringingViewModelProvider).challenge,
        assignedChallenge,
      );

      // Calling emergency off early is ignored.
      await vm.triggerEmergencyOff(now: now);
      expect(bridge.stoppedCalls, isEmpty);

      vm.recordFailedAttempt('Timer expired');
      expect(container.read(ringingViewModelProvider).failedAttempts, 2);
      expect(container.read(ringingViewModelProvider).showEmergencyOff, isTrue);

      await vm.triggerEmergencyOff(now: now);
      expect(bridge.stoppedCalls.single.reason, 'emergency_off');
      expect(repo.emergencyLogs, hasLength(1));
      expect(repo.emergencyLogs.single.alarmId, 10);
      expect(repo.emergencyLogs.single.failedAttempts, 2);
      expect(cacheStore.clearAllCalls, 1);
      // One-shot alarm is disabled after dismissal.
      expect((await repo.getAlarmById(10))?.isEnabled, isFalse);
    });

    test('passing challenge stops ringing and reschedules repeating alarm',
        () async {
      final now = DateTime(2026, 5, 11, 8, 0); // Monday
      bridge.pendingAlarm = PendingRingingAlarm(
        id: 11,
        hour: 8,
        minute: 0,
        label: 'Repeating',
        repeatDaysBitmask: 31,
        startedAtMillis: now.millisecondsSinceEpoch,
      );

      final vm = container.read(ringingViewModelProvider.notifier);
      await vm.initialize(now: now);

      final unlocked = await vm.requestTakeSelfie();
      expect(unlocked, isTrue);
      expect(
        container.read(ringingViewModelProvider).phase,
        RingingPhase.challenging,
      );

      await vm.completeChallengePassed(now: now);
      expect(bridge.stoppedCalls.single.reason, 'challenge_passed');
      expect(cacheStore.clearAllCalls, 1);
      expect((await repo.getAlarmById(11))?.isEnabled, isTrue);
      expect(scheduler.scheduled.containsKey(11), isTrue);
      expect(scheduler.scheduled[11], DateTime(2026, 5, 12, 8, 0));
    });

    test('never picks a challenge that was turned off in SettingsRepository',
        () async {
      await settingsRepo.save(
        const AppSettings(
          enabledChallenges: {ChallengeType.turnHeadRight},
        ),
      );
      final now = DateTime(2026, 5, 11, 7, 0);
      bridge.pendingAlarm = PendingRingingAlarm(
        id: 10,
        hour: 7,
        minute: 0,
        label: 'Work',
        repeatDaysBitmask: 0,
        startedAtMillis: now.millisecondsSinceEpoch,
      );

      final vm = container.read(ringingViewModelProvider.notifier);
      await vm.initialize(now: now);

      expect(
        container.read(ringingViewModelProvider).challenge,
        ChallengeType.turnHeadRight,
      );
    });
  });
}
