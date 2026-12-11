package com.example.selfie_alarm

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build

object AlarmScheduler {
    const val EXTRA_ALARM_ID = "extra_alarm_id"
    const val EXTRA_ALARM_LABEL = "extra_alarm_label"
    const val EXTRA_ALARM_HOUR = "extra_alarm_hour"
    const val EXTRA_ALARM_MINUTE = "extra_alarm_minute"
    const val EXTRA_ALARM_REPEAT_MASK = "extra_alarm_repeat_mask"
    const val EXTRA_ALARM_SOUND_URI = "extra_alarm_sound_uri"
    const val EXTRA_ALARM_VIBRATE = "extra_alarm_vibrate"
    const val EXTRA_ALARM_GRADUAL_VOLUME = "extra_alarm_gradual_volume"
    const val EXTRA_ALARM_IS_TEST = "extra_alarm_is_test"

    const val TEST_ALARM_ID = 999_001

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return alarmManager.canScheduleExactAlarms()
    }

    fun scheduleAlarm(context: Context, record: AlarmRecord): Boolean {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        if (!canScheduleExactAlarms(context)) {
            return false
        }

        val triggerAt = if (record.triggerAtMillis > System.currentTimeMillis()) {
            record.triggerAtMillis
        } else {
            AlarmRecord.computeNextTriggerMillis(
                hour = record.hour,
                minute = record.minute,
                repeatDaysBitmask = record.repeatDaysBitmask,
            )
        }

        val normalized = record.copy(triggerAtMillis = triggerAt)
        if (!normalized.isTestAlarm) {
            AlarmMirrorStore.saveAlarm(context, normalized)
        }

        val fireIntent = buildFirePendingIntent(context, normalized)
        val showIntent = PendingIntent.getActivity(
            context,
            normalized.id,
            Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val clockInfo = AlarmManager.AlarmClockInfo(triggerAt, showIntent)
        alarmManager.setAlarmClock(clockInfo, fireIntent)
        return true
    }

    fun scheduleTestAlarm(context: Context, delaySeconds: Int = 60): Long {
        val triggerAt = System.currentTimeMillis() + delaySeconds * 1000L
        val cal = java.util.Calendar.getInstance().apply { timeInMillis = triggerAt }
        val record = AlarmRecord(
            id = TEST_ALARM_ID,
            hour = cal.get(java.util.Calendar.HOUR_OF_DAY),
            minute = cal.get(java.util.Calendar.MINUTE),
            label = "Test Alarm",
            repeatDaysBitmask = 0,
            soundUri = null,
            vibrate = true,
            gradualVolume = false,
            triggerAtMillis = triggerAt,
            isTestAlarm = true,
        )
        scheduleAlarm(context, record)
        return triggerAt
    }

    fun cancelAlarm(context: Context, alarmId: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            action = "com.example.selfie_alarm.ACTION_FIRE_ALARM_$alarmId"
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            alarmId,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pendingIntent != null) {
            alarmManager.cancel(pendingIntent)
            pendingIntent.cancel()
        }
        AlarmMirrorStore.removeAlarm(context, alarmId)
    }

    fun rescheduleAll(context: Context) {
        val now = System.currentTimeMillis()
        val alarms = AlarmMirrorStore.getAllAlarms(context)
        for (alarm in alarms) {
            val nextTrigger = AlarmRecord.computeNextTriggerMillis(
                hour = alarm.hour,
                minute = alarm.minute,
                repeatDaysBitmask = alarm.repeatDaysBitmask,
                nowMillis = now,
            )
            scheduleAlarm(context, alarm.copy(triggerAtMillis = nextTrigger))
        }
    }

    private fun buildFirePendingIntent(context: Context, record: AlarmRecord): PendingIntent {
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            action = "com.example.selfie_alarm.ACTION_FIRE_ALARM_${record.id}"
            putExtra(EXTRA_ALARM_ID, record.id)
            putExtra(EXTRA_ALARM_LABEL, record.label)
            putExtra(EXTRA_ALARM_HOUR, record.hour)
            putExtra(EXTRA_ALARM_MINUTE, record.minute)
            putExtra(EXTRA_ALARM_REPEAT_MASK, record.repeatDaysBitmask)
            putExtra(EXTRA_ALARM_SOUND_URI, record.soundUri)
            putExtra(EXTRA_ALARM_VIBRATE, record.vibrate)
            putExtra(EXTRA_ALARM_GRADUAL_VOLUME, record.gradualVolume)
            putExtra(EXTRA_ALARM_IS_TEST, record.isTestAlarm)
        }
        return PendingIntent.getBroadcast(
            context,
            record.id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
