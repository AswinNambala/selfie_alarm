import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/core/platform/native_alarm_channel.dart';
import 'package:selfie_alarm/core/utils/photo_cache_cleaner.dart';
import 'package:selfie_alarm/features/alarms/domain/alarm.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_providers.dart';
import 'package:selfie_alarm/features/challenge/domain/challenge_type.dart';
import 'package:selfie_alarm/features/ringing/domain/ringing_timeout_policy.dart';
import 'package:selfie_alarm/features/ringing/presentation/ringing_providers.dart';
import 'package:selfie_alarm/features/ringing/presentation/ringing_view_model.dart';

import '../alarms/fake_alarm_repository.dart';

class FakeNativeAlarmBridge implements NativeAlarmBridge {
  PendingRingingAlarm? pendingAlarm;
  bool keyguardDismissResult = true;
  final List<({int alarmId, String reason})> stoppedCalls = [];
  PickedRingtone? nextPickedRingtone;
  PickedRingtone? nextPickedAudioFile;
  String? lastDefaultRingtoneUri;
  int setDefaultRingtoneCalls = 0;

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

  @override
  Future<PickedRingtone?> pickSystemRingtone({String? currentUri}) async =>
      nextPickedRingtone;

  @override
  Future<PickedRingtone?> pickAudioFile() async => nextPickedAudioFile;

  @override
  Future<void> setDefaultRingtone(String? uri) async {
    setDefaultRingtoneCalls++;
    lastDefaultRingtoneUri = uri;
  }

  @override
  Future<String> getRingtoneTitle(String? uri) async =>
      uri == null ? 'System default alarm' : 'Custom Tone';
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

  group('RingingViewModel', () {
    late FakeAlarmRepository repo;
    late FakeAlarmSchedulerPort scheduler;
    late FakeNativeAlarmBridge bridge;
    late FakePhotoCacheStore cacheStore;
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
      container = ProviderContainer(
        overrides: [
          alarmRepositoryProvider.overrideWithValue(repo),
          alarmSchedulerPortProvider.overrideWithValue(scheduler),
          nativeAlarmBridgeProvider.overrideWithValue(bridge),
          photoCacheStoreProvider.overrideWithValue(cacheStore),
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

      expect(container.read(ringingViewModelProvider).challenge, ChallengeType.smile);
      expect(container.read(ringingViewModelProvider).showEmergencyOff, isFalse);

      vm.recordFailedAttempt('No smile detected');
      expect(container.read(ringingViewModelProvider).failedAttempts, 1);
      expect(container.read(ringingViewModelProvider).showEmergencyOff, isFalse);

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
  });
}
