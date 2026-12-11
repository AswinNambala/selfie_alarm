import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/core/platform/native_alarm_channel.dart';
import 'package:selfie_alarm/features/alarms/domain/alarm.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel(MethodChannelNativeAlarmBridge.channelName);
  final calls = <MethodCall>[];
  late MethodChannelNativeAlarmBridge bridge;

  setUp(() {
    calls.clear();
    bridge = const MethodChannelNativeAlarmBridge(channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'scheduleAlarm':
          return true;
        case 'scheduleTestAlarm':
          return DateTime(2026, 5, 11, 7, 1).millisecondsSinceEpoch;
        case 'getPendingRingingAlarm':
          return <String, Object?>{
            'id': 42,
            'hour': 6,
            'minute': 30,
            'label': 'Wake up',
            'repeatDaysBitmask': 31,
            'startedAtMillis': DateTime(2026, 5, 11, 6, 30).millisecondsSinceEpoch,
            'isTestAlarm': false,
          };
        case 'requestDismissKeyguard':
        case 'canScheduleExactAlarms':
        case 'canUseFullScreenIntent':
        case 'isIgnoringBatteryOptimizations':
          return true;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('scheduleAlarm sends complete payload over MethodChannel', () async {
    const alarm = Alarm(
      id: 7,
      hour: 6,
      minute: 45,
      label: 'Run',
      repeatDays: {1, 3, 5},
      vibrate: true,
      gradualVolume: false,
    );
    final triggerAt = DateTime(2026, 5, 11, 6, 45);

    final ok = await bridge.scheduleAlarm(alarm, triggerAt);
    expect(ok, isTrue);
    expect(calls.single.method, 'scheduleAlarm');
    final args = calls.single.arguments as Map<Object?, Object?>;
    expect(args['id'], 7);
    expect(args['hour'], 6);
    expect(args['minute'], 45);
    expect(args['repeatDaysBitmask'], alarm.repeatDaysBitmask);
    expect(args['triggerAtMillis'], triggerAt.millisecondsSinceEpoch);
  });

  test('getPendingRingingAlarm parses native payload', () async {
    final pending = await bridge.getPendingRingingAlarm();
    expect(pending, isNotNull);
    expect(pending!.id, 42);
    expect(pending.formattedTime, '06:30');
    expect(pending.label, 'Wake up');
    expect(pending.isRepeating, isTrue);
  });

  test('stopRinging, cancelAlarm, and settings helpers invoke expected methods',
      () async {
    await bridge.cancelAlarm(7);
    await bridge.stopRinging(alarmId: 42, reason: 'challenge_passed');
    expect(await bridge.requestDismissKeyguard(), isTrue);
    expect(await bridge.canScheduleExactAlarms(), isTrue);
    expect(await bridge.canUseFullScreenIntent(), isTrue);
    await bridge.openExactAlarmSettings();
    await bridge.openBatterySettings();

    expect(
      calls.map((c) => c.method).toList(),
      [
        'cancelAlarm',
        'stopRinging',
        'requestDismissKeyguard',
        'canScheduleExactAlarms',
        'canUseFullScreenIntent',
        'openExactAlarmSettings',
        'openBatterySettings',
      ],
    );
  });
}
