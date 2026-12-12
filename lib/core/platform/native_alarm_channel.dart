import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/alarms/domain/alarm.dart';
import '../../features/alarms/domain/alarm_scheduler_port.dart';

/// Snapshot of an alarm currently ringing natively.
@immutable
class PendingRingingAlarm {
  const PendingRingingAlarm({
    required this.id,
    required this.hour,
    required this.minute,
    required this.label,
    required this.repeatDaysBitmask,
    required this.startedAtMillis,
    this.isTestAlarm = false,
  });

  factory PendingRingingAlarm.fromMap(Map<Object?, Object?> map) {
    return PendingRingingAlarm(
      id: (map['id'] as num?)?.toInt() ?? -1,
      hour: (map['hour'] as num?)?.toInt() ?? 0,
      minute: (map['minute'] as num?)?.toInt() ?? 0,
      label: (map['label'] as String?) ?? '',
      repeatDaysBitmask: (map['repeatDaysBitmask'] as num?)?.toInt() ?? 0,
      startedAtMillis: (map['startedAtMillis'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      isTestAlarm: (map['isTestAlarm'] as bool?) ?? false,
    );
  }

  final int id;
  final int hour;
  final int minute;
  final String label;
  final int repeatDaysBitmask;
  final int startedAtMillis;
  final bool isTestAlarm;

  bool get isRepeating => repeatDaysBitmask != 0;

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  DateTime get startedAt =>
      DateTime.fromMillisecondsSinceEpoch(startedAtMillis);
}

/// Selected ringtone or audio file returned by the Android system picker.
@immutable
class PickedRingtone {
  const PickedRingtone({
    required this.uri,
    required this.title,
  });

  factory PickedRingtone.fromMap(Map<Object?, Object?> map) {
    return PickedRingtone(
      uri: (map['uri'] as String?) ?? '',
      title: (map['title'] as String?) ?? 'Custom ringtone',
    );
  }

  final String uri;
  final String title;
}

/// Abstract bridge to Android native alarm scheduling, ringing, and settings.
abstract class NativeAlarmBridge {
  Future<bool> scheduleAlarm(Alarm alarm, DateTime triggerAt);
  Future<void> cancelAlarm(int alarmId);
  Future<DateTime> scheduleTestAlarm({int delaySeconds = 60});
  Future<void> stopRinging({required int alarmId, required String reason});
  Future<PendingRingingAlarm?> getPendingRingingAlarm();
  Future<bool> requestDismissKeyguard();
  Future<bool> canScheduleExactAlarms();
  Future<void> openExactAlarmSettings();
  Future<void> openBatterySettings();
  Future<bool> isIgnoringBatteryOptimizations();
  Future<bool> canUseFullScreenIntent();
  Future<void> openFullScreenIntentSettings();
  Future<PickedRingtone?> pickSystemRingtone({String? currentUri});
  Future<PickedRingtone?> pickAudioFile();
  Future<void> setDefaultRingtone(String? uri);
  Future<String> getRingtoneTitle(String? uri);
}

/// MethodChannel implementation backed by [AlarmMethodChannelHandler] in Kotlin.
class MethodChannelNativeAlarmBridge implements NativeAlarmBridge {
  const MethodChannelNativeAlarmBridge([
    this._channel = const MethodChannel(channelName),
  ]);

  static const String channelName = 'com.example.selfie_alarm/native_alarm';

  final MethodChannel _channel;

  @override
  Future<bool> scheduleAlarm(Alarm alarm, DateTime triggerAt) async {
    final result = await _channel.invokeMethod<bool>('scheduleAlarm', {
      'id': alarm.id,
      'hour': alarm.hour,
      'minute': alarm.minute,
      'label': alarm.label,
      'repeatDaysBitmask': alarm.repeatDaysBitmask,
      'soundUri': alarm.soundUri,
      'vibrate': alarm.vibrate,
      'gradualVolume': alarm.gradualVolume,
      'triggerAtMillis': triggerAt.millisecondsSinceEpoch,
    });
    return result ?? false;
  }

  @override
  Future<void> cancelAlarm(int alarmId) async {
    await _channel.invokeMethod<void>('cancelAlarm', {'alarmId': alarmId});
  }

  @override
  Future<DateTime> scheduleTestAlarm({int delaySeconds = 60}) async {
    final millis = await _channel.invokeMethod<int>(
      'scheduleTestAlarm',
      {'delaySeconds': delaySeconds},
    );
    return DateTime.fromMillisecondsSinceEpoch(
      millis ??
          DateTime.now()
              .add(Duration(seconds: delaySeconds))
              .millisecondsSinceEpoch,
    );
  }

  @override
  Future<void> stopRinging({
    required int alarmId,
    required String reason,
  }) async {
    await _channel.invokeMethod<void>('stopRinging', {
      'alarmId': alarmId,
      'reason': reason,
    });
  }

  @override
  Future<PendingRingingAlarm?> getPendingRingingAlarm() async {
    final raw = await _channel
        .invokeMethod<Map<Object?, Object?>>('getPendingRingingAlarm');
    if (raw == null) return null;
    return PendingRingingAlarm.fromMap(raw);
  }

  @override
  Future<bool> requestDismissKeyguard() async {
    final unlocked =
        await _channel.invokeMethod<bool>('requestDismissKeyguard');
    return unlocked ?? false;
  }

  @override
  Future<bool> canScheduleExactAlarms() async {
    final allowed =
        await _channel.invokeMethod<bool>('canScheduleExactAlarms');
    return allowed ?? false;
  }

  @override
  Future<void> openExactAlarmSettings() async {
    await _channel.invokeMethod<void>('openExactAlarmSettings');
  }

  @override
  Future<void> openBatterySettings() async {
    await _channel.invokeMethod<void>('openBatterySettings');
  }

  @override
  Future<bool> isIgnoringBatteryOptimizations() async {
    final ignored =
        await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations');
    return ignored ?? false;
  }

  @override
  Future<bool> canUseFullScreenIntent() async {
    final allowed =
        await _channel.invokeMethod<bool>('canUseFullScreenIntent');
    return allowed ?? false;
  }

  @override
  Future<void> openFullScreenIntentSettings() async {
    await _channel.invokeMethod<void>('openFullScreenIntentSettings');
  }

  @override
  Future<PickedRingtone?> pickSystemRingtone({String? currentUri}) async {
    final raw = await _channel.invokeMethod<Map<Object?, Object?>>(
      'pickSystemRingtone',
      {'currentUri': currentUri},
    );
    if (raw == null) return null;
    final picked = PickedRingtone.fromMap(raw);
    return picked.uri.isEmpty ? null : picked;
  }

  @override
  Future<PickedRingtone?> pickAudioFile() async {
    final raw =
        await _channel.invokeMethod<Map<Object?, Object?>>('pickAudioFile');
    if (raw == null) return null;
    final picked = PickedRingtone.fromMap(raw);
    return picked.uri.isEmpty ? null : picked;
  }

  @override
  Future<void> setDefaultRingtone(String? uri) async {
    await _channel.invokeMethod<void>('setDefaultRingtone', {'uri': uri});
  }

  @override
  Future<String> getRingtoneTitle(String? uri) async {
    if (uri == null || uri.isEmpty) return 'System default alarm';
    final title = await _channel.invokeMethod<String>(
      'getRingtoneTitle',
      {'uri': uri},
    );
    return title ?? 'Custom ringtone';
  }
}

/// Adapts [NativeAlarmBridge] to the domain [AlarmSchedulerPort].
class NativeAlarmSchedulerPort implements AlarmSchedulerPort {
  const NativeAlarmSchedulerPort(this._bridge);

  final NativeAlarmBridge _bridge;

  @override
  Future<void> scheduleAlarm(Alarm alarm, DateTime triggerAt) async {
    await _bridge.scheduleAlarm(alarm, triggerAt);
  }

  @override
  Future<void> cancelAlarm(int alarmId) async {
    await _bridge.cancelAlarm(alarmId);
  }
}

final nativeAlarmBridgeProvider = Provider<NativeAlarmBridge>((ref) {
  return const MethodChannelNativeAlarmBridge();
});
