package com.example.selfie_alarm

import android.app.Activity
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.OpenableColumns
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class AlarmMethodChannelHandler(
    private val activity: Activity,
) : MethodChannel.MethodCallHandler {

    private var pendingPickerResult: MethodChannel.Result? = null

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
            "pickSystemRingtone" -> handlePickSystemRingtone(call, result)
            "pickAudioFile" -> handlePickAudioFile(result)
            "setDefaultRingtone" -> {
                val uri = call.argument<String>("uri")
                AlarmMirrorStore.setDefaultSoundUri(activity, uri)
                result.success(null)
            }
            "getRingtoneTitle" -> {
                val uriStr = call.argument<String>("uri")
                result.success(resolveUriTitle(uriStr))
            }
            else -> result.notImplemented()
        }
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQ_PICK_RINGTONE && requestCode != REQ_PICK_AUDIO_FILE) {
            return false
        }
        val callback = pendingPickerResult
        pendingPickerResult = null
        if (callback == null) return true

        if (resultCode != Activity.RESULT_OK || data == null) {
            callback.success(null)
            return true
        }

        val uri: Uri? = if (requestCode == REQ_PICK_RINGTONE) {
            @Suppress("DEPRECATION")
            data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
        } else {
            data.data?.also { pickedUri ->
                try {
                    activity.contentResolver.takePersistableUriPermission(
                        pickedUri,
                        Intent.FLAG_GRANT_READ_URI_PERMISSION,
                    )
                } catch (_: SecurityException) {
                }
            }
        }

        if (uri == null) {
            callback.success(null)
            return true
        }

        val uriString = uri.toString()
        val title = resolveUriTitle(uriString)
        callback.success(mapOf("uri" to uriString, "title" to title))
        return true
    }

    private fun handlePickSystemRingtone(call: MethodCall, result: MethodChannel.Result) {
        pendingPickerResult?.success(null)
        pendingPickerResult = result
        val currentUriStr = call.argument<String>("currentUri")
        val existingUri = if (!currentUriStr.isNullOrBlank() && currentUriStr.contains("://")) {
            Uri.parse(currentUriStr)
        } else {
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
        }

        val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
            putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALL)
            putExtra(RingtoneManager.EXTRA_RINGTONE_TITLE, "Select Alarm Ringtone")
            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
            putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, existingUri)
        }
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQ_PICK_RINGTONE)
        } catch (e: Exception) {
            pendingPickerResult = null
            result.error("PICKER_UNAVAILABLE", e.message, null)
        }
    }

    private fun handlePickAudioFile(result: MethodChannel.Result) {
        pendingPickerResult?.success(null)
        pendingPickerResult = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "audio/*"
            addFlags(
                Intent.FLAG_GRANT_READ_URI_PERMISSION or
                    Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION,
            )
        }
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQ_PICK_AUDIO_FILE)
        } catch (e: Exception) {
            pendingPickerResult = null
            result.error("PICKER_UNAVAILABLE", e.message, null)
        }
    }

    private fun resolveUriTitle(uriStr: String?): String {
        if (uriStr.isNullOrBlank() || !uriStr.contains("://")) {
            return "System default alarm"
        }
        val uri = Uri.parse(uriStr)
        // First try querying OpenableColumns.DISPLAY_NAME (works for picked MP3/M4A files).
        try {
            activity.contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) {
                        val name = cursor.getString(idx)
                        if (!name.isNullOrBlank()) {
                            return name.substringBeforeLast('.')
                        }
                    }
                }
            }
        } catch (_: Exception) {
        }
        // Fallback to RingtoneManager title (works for system ringtones).
        return try {
            RingtoneManager.getRingtone(activity, uri)?.getTitle(activity) ?: "Custom ringtone"
        } catch (_: Exception) {
            "Custom ringtone"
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
        private const val REQ_PICK_RINGTONE = 7001
        private const val REQ_PICK_AUDIO_FILE = 7002

        fun register(activity: Activity, flutterEngine: FlutterEngine): AlarmMethodChannelHandler {
            val handler = AlarmMethodChannelHandler(activity)
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
                .setMethodCallHandler(handler)
            return handler
        }
    }
}
