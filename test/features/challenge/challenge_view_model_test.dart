import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/core/platform/native_alarm_channel.dart';
import 'package:selfie_alarm/core/utils/photo_cache_cleaner.dart';
import 'package:selfie_alarm/features/alarms/presentation/alarm_providers.dart';
import 'package:selfie_alarm/features/challenge/domain/challenge_type.dart';
import 'package:selfie_alarm/features/challenge/domain/face_snapshot.dart';
import 'package:selfie_alarm/features/challenge/domain/light_profile.dart';
import 'package:selfie_alarm/features/challenge/presentation/challenge_providers.dart';
import 'package:selfie_alarm/features/challenge/presentation/challenge_view_model.dart';
import 'package:selfie_alarm/features/ringing/presentation/ringing_providers.dart';

import '../alarms/fake_alarm_repository.dart';
import '../ringing/ringing_view_model_test.dart';

void main() {
  group('ChallengeViewModel', () {
    late FakeAlarmRepository repo;
    late FakeNativeAlarmBridge bridge;
    late FakePhotoCacheStore cache;
    late ProviderContainer container;

    setUp(() {
      repo = FakeAlarmRepository();
      bridge = FakeNativeAlarmBridge()
        ..pendingAlarm = PendingRingingAlarm(
          id: 99,
          hour: 7,
          minute: 0,
          label: 'Morning',
          repeatDaysBitmask: 0,
          startedAtMillis: DateTime(2026, 5, 11, 7, 0).millisecondsSinceEpoch,
        );
      cache = FakePhotoCacheStore();
      container = ProviderContainer(
        overrides: [
          alarmRepositoryProvider.overrideWithValue(repo),
          alarmSchedulerPortProvider
              .overrideWithValue(FakeAlarmSchedulerPort()),
          nativeAlarmBridgeProvider.overrideWithValue(bridge),
          photoCacheStoreProvider.overrideWithValue(cache),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await repo.dispose();
    });

    test('triggers still capture after hold and deletes photo on pass',
        () async {
      final t0 = DateTime(2026, 5, 11, 7, 0, 5);
      await container.read(ringingViewModelProvider.notifier).initialize(now: t0);

      final vm = container.read(challengeViewModelProvider.notifier);
      vm.startAttempt(ChallengeType.smile, now: t0);

      const easySmile = FaceSnapshot(
        faceCount: 1,
        smilingProb: 0.40,
        leftEyeOpenProb: 0.8,
        rightEyeOpenProb: 0.8,
        faceSizeRatio: 0.25,
        luminance: 140,
      );

      expect(vm.processLiveSnapshot(easySmile, now: t0), isFalse);
      expect(
        vm.processLiveSnapshot(
          easySmile,
          now: t0.add(const Duration(milliseconds: 200)),
        ),
        isFalse,
      );
      expect(
        vm.processLiveSnapshot(
          easySmile,
          now: t0.add(const Duration(milliseconds: 500)),
        ),
        isTrue,
      );

      final passed = await vm.evaluateCapturedStill(
        stillSnapshot: easySmile,
        capturedPhotoPath: '/cache/pass.jpg',
      );
      expect(passed, isTrue);
      expect(cache.deletedFiles, contains('/cache/pass.jpg'));
      expect(bridge.stoppedCalls.single.reason, 'challenge_passed');
    });

    test('failed still deletes photo immediately and increments failedAttempts',
        () async {
      final t0 = DateTime(2026, 5, 11, 7, 0, 5);
      await container.read(ringingViewModelProvider.notifier).initialize(now: t0);

      final vm = container.read(challengeViewModelProvider.notifier);
      vm.startAttempt(ChallengeType.smile, now: t0);

      const noSmile = FaceSnapshot(
        faceCount: 1,
        smilingProb: 0.05,
        leftEyeOpenProb: 0.9,
        rightEyeOpenProb: 0.9,
        faceSizeRatio: 0.3,
        luminance: 20, // Dark -> activates fill light
      );
      vm.processLiveSnapshot(noSmile, now: t0);
      expect(
        container.read(challengeViewModelProvider).lightProfile,
        LightProfile.dark,
      );
      expect(container.read(challengeViewModelProvider).fillLightActive, isTrue);

      final passed = await vm.evaluateCapturedStill(
        stillSnapshot: noSmile,
        capturedPhotoPath: '/cache/fail.jpg',
      );
      expect(passed, isFalse);
      expect(cache.deletedFiles, contains('/cache/fail.jpg'));
      expect(container.read(ringingViewModelProvider).failedAttempts, 1);
    });

    test('20s timer expiry fails attempt and increments failedAttempts',
        () async {
      final t0 = DateTime(2026, 5, 11, 7, 0, 5);
      await container.read(ringingViewModelProvider.notifier).initialize(now: t0);

      final vm = container.read(challengeViewModelProvider.notifier);
      vm.startAttempt(ChallengeType.smile, now: t0);

      for (var i = 0; i < 20; i++) {
        vm.tickCountdown();
      }
      expect(
        container.read(challengeViewModelProvider).outcome,
        ChallengeAttemptOutcome.failed,
      );
      expect(container.read(ringingViewModelProvider).failedAttempts, 1);
    });

    test(
      'fill light latches ON once dark room is detected and never blinks off when screen illuminates face',
      () async {
        final t0 = DateTime(2026, 5, 11, 7, 0, 5);
        await container
            .read(ringingViewModelProvider.notifier)
            .initialize(now: t0);

        final vm = container.read(challengeViewModelProvider.notifier);
        vm.startAttempt(ChallengeType.smile, now: t0);

        // Frame 1: dark room -> activates fill light.
        vm.processLiveSnapshot(
          const FaceSnapshot(faceCount: 0, luminance: 18),
          now: t0,
        );
        expect(container.read(challengeViewModelProvider).fillLightActive, isTrue);

        // Frame 2: screen fill light brightens camera frame -> must STAY latched ON.
        vm.processLiveSnapshot(
          const FaceSnapshot(faceCount: 1, luminance: 135, faceSizeRatio: 0.25),
          now: t0.add(const Duration(milliseconds: 100)),
        );
        expect(container.read(challengeViewModelProvider).fillLightActive, isTrue);
        expect(
          container.read(challengeViewModelProvider).lightProfile,
          LightProfile.dark,
        );
      },
    );
  });
}
