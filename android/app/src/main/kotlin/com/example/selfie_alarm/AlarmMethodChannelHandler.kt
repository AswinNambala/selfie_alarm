package com.example.selfie_alarm

import android.app.Activity
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class AlarmMethodChannelHandler(
    private val activity: Activity,
) : MethodChannel.MethodCallHandler {

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "scheduleAlarm" -> handleScheduleAlarm(call, result)
            "cancelAlarm" -> handleCancelAlarm(call, result)
            "scheduleTestAlarm" -> handleScheduleTestAlarm(call, result)
            "stopRinging" -> handleStopRinging(call, result)
            "getPendingRingingAlarm" -> result.success(AlarmMirrorStore.getPendingRingingMap(activity))
            "requestDismissKeyguard" -> handleRequestDismissKeyguard(result)
            "canScheduleExactAlarms" -> result.success(AlarmScheduler.canScheduleExactAlarms(activity))
            "openExactAlarmSettings" -> {
                openExactAlarmSettings()
                result.success(null)
            }
            "openBatterySettings" -> {
                openBatterySettings()
                result.success(null)
            }
            "isIgnoringBatteryOptimizations" -> result.success(isIgnoringBatteryOptimizations())
            "canUseFullScreenIntent" -> result.success(canUseFullScreenIntent())
            "openFullScreenIntentSettings" -> {
                openFullScreenIntentSettings()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun handleScheduleAlarm(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<Int>("id")
        val hour = call.argument<Int>("hour")
        val minute = call.argument<Int>("minute")
        val triggerAtMillis = call.argument<Number>("triggerAtMillis")?.toLong()
        if (id == null || hour == null || minute == null || triggerAtMillis == null) {
            result.error("INVALID_ARGS", "Missing required alarm arguments", null)
            return
        }

        val record = AlarmRecord(
            id = id,
            hour = hour,
            minute = minute,
            label = call.argument<String>("label") ?: "",
            repeatDaysBitmask = call.argument<Int>("repeatDaysBitmask") ?: 0,
            soundUri = call.argument<String>("soundUri"),
            vibrate = call.argument<Boolean>("vibrate") ?: true,
            gradualVolume = call.argument<Boolean>("gradualVolume") ?: true,
            triggerAtMillis = triggerAtMillis,
        )
        val scheduled = AlarmScheduler.scheduleAlarm(activity, record)
        result.success(scheduled)
    }

    private fun handleCancelAlarm(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<Int>("alarmId")
        if (id == null) {
            result.error("INVALID_ARGS", "Missing alarmId", null)
            return
        }
        AlarmScheduler.cancelAlarm(activity, id)
        result.success(null)
    }

    private fun handleScheduleTestAlarm(call: MethodCall, result: MethodChannel.Result) {
        val delaySeconds = call.argument<Int>("delaySeconds") ?: 60
        val triggerAt = AlarmScheduler.scheduleTestAlarm(activity, delaySeconds)
        result.success(triggerAt)
    }

    private fun handleStopRinging(call: MethodCall, result: MethodChannel.Result) {
        AlarmRingService.stop(activity)
        AlarmMirrorStore.clearPendingRinging(activity)
        if (activity is RingActivity) {
            activity.finishAndRemoveTask()
        }
        result.success(null)
    }

    private fun handleRequestDismissKeyguard(result: MethodChannel.Result) {
        val keyguardManager = activity.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        if (!keyguardManager.isKeyguardLocked) {
            result.success(true)
            return
        }
        keyguardManager.requestDismissKeyguard(
            activity,
            object : KeyguardManager.KeyguardDismissCallback() {
                override fun onDismissSucceeded() {
                    result.success(true)
                }

                override fun onDismissCancelled() {
                    result.success(false)
                }

                override fun onDismissError() {
                    result.success(false)
                }
            },
        )
    }

    private fun canUseFullScreenIntent(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val notificationManager =
            activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return notificationManager.canUseFullScreenIntent()
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        val pm = activity.getSystemService(Context.POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(activity.packageName)
    }

    private fun openExactAlarmSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                data = Uri.parse("package:${activity.packageName}")
            }
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:${activity.packageName}")
            }
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        activity.startActivity(intent)
    }

    private fun openFullScreenIntentSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                data = Uri.parse("package:${activity.packageName}")
            }
        } else {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
            }
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        activity.startActivity(intent)
    }

    private fun openBatterySettings() {
        val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            activity.startActivity(intent)
        } catch (_: Exception) {
            val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:${activity.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            activity.startActivity(fallback)
        }
    }

    companion object {
        const val CHANNEL_NAME = "com.example.selfie_alarm/native_alarm"

        fun register(activity: Activity, flutterEngine: FlutterEngine) {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
                .setMethodCallHandler(AlarmMethodChannelHandler(activity))
        }
    }
}
