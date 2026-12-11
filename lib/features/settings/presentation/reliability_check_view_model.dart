import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/platform/native_alarm_channel.dart';

@immutable
class ReliabilityStatus {
  const ReliabilityStatus({
    this.cameraGranted = false,
    this.notificationsGranted = false,
    this.exactAlarmsAllowed = false,
    this.fullScreenIntentAllowed = false,
    this.batteryUnrestricted = false,
  });

  final bool cameraGranted;
  final bool notificationsGranted;
  final bool exactAlarmsAllowed;
  final bool fullScreenIntentAllowed;
  final bool batteryUnrestricted;

  bool get allReady =>
      cameraGranted &&
      notificationsGranted &&
      exactAlarmsAllowed &&
      fullScreenIntentAllowed &&
      batteryUnrestricted;

  int get readyCount => [
        cameraGranted,
        notificationsGranted,
        exactAlarmsAllowed,
        fullScreenIntentAllowed,
        batteryUnrestricted,
      ].where((v) => v).length;
}

/// ViewModel handling permission and alarm reliability checks without plugin calls in Views.
class ReliabilityCheckViewModel extends AsyncNotifier<ReliabilityStatus> {
  @override
  Future<ReliabilityStatus> build() => _checkAll();

  Future<void> refresh() async {
    state = AsyncData(await _checkAll());
  }

  Future<void> requestCamera() async {
    await Permission.camera.request();
    await refresh();
  }

  Future<void> requestNotifications() async {
    await Permission.notification.request();
    await refresh();
  }

  Future<void> openExactAlarmSettings() async {
    await ref.read(nativeAlarmBridgeProvider).openExactAlarmSettings();
  }

  Future<void> openFullScreenIntentSettings() async {
    await ref.read(nativeAlarmBridgeProvider).openFullScreenIntentSettings();
  }

  Future<void> openBatterySettings() async {
    await ref.read(nativeAlarmBridgeProvider).openBatterySettings();
  }

  Future<ReliabilityStatus> _checkAll() async {
    final bridge = ref.read(nativeAlarmBridgeProvider);
    final camera = await _safePermissionGranted(Permission.camera);
    final notifications = await _safePermissionGranted(Permission.notification);
    final exact = await _safeCall(bridge.canScheduleExactAlarms);
    final fullScreen = await _safeCall(bridge.canUseFullScreenIntent);
    final battery = await _safeCall(bridge.isIgnoringBatteryOptimizations);

    return ReliabilityStatus(
      cameraGranted: camera,
      notificationsGranted: notifications,
      exactAlarmsAllowed: exact,
      fullScreenIntentAllowed: fullScreen,
      batteryUnrestricted: battery,
    );
  }

  Future<bool> _safePermissionGranted(Permission permission) async {
    try {
      return await permission.isGranted;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _safeCall(Future<bool> Function() fn) async {
    try {
      return await fn();
    } catch (_) {
      return false;
    }
  }
}

final reliabilityCheckViewModelProvider =
    AsyncNotifierProvider<ReliabilityCheckViewModel, ReliabilityStatus>(
  ReliabilityCheckViewModel.new,
);
