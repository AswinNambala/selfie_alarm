package com.example.selfie_alarm

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alarmId = intent.getIntExtra(AlarmScheduler.EXTRA_ALARM_ID, -1)
        if (alarmId == -1) return

        val record = AlarmRecord(
            id = alarmId,
            hour = intent.getIntExtra(AlarmScheduler.EXTRA_ALARM_HOUR, 7),
            minute = intent.getIntExtra(AlarmScheduler.EXTRA_ALARM_MINUTE, 0),
            label = intent.getStringExtra(AlarmScheduler.EXTRA_ALARM_LABEL) ?: "",
            repeatDaysBitmask = intent.getIntExtra(AlarmScheduler.EXTRA_ALARM_REPEAT_MASK, 0),
            soundUri = intent.getStringExtra(AlarmScheduler.EXTRA_ALARM_SOUND_URI),
            vibrate = intent.getBooleanExtra(AlarmScheduler.EXTRA_ALARM_VIBRATE, true),
            gradualVolume = intent.getBooleanExtra(AlarmScheduler.EXTRA_ALARM_GRADUAL_VOLUME, true),
            triggerAtMillis = System.currentTimeMillis(),
            isTestAlarm = intent.getBooleanExtra(AlarmScheduler.EXTRA_ALARM_IS_TEST, false),
        )

        // Immediately schedule the next occurrence for repeating alarms so a missed
        // alarm or process death never breaks the recurring schedule.
        if (record.isRepeating && !record.isTestAlarm) {
            val nextMillis = AlarmRecord.computeNextTriggerMillis(
                hour = record.hour,
                minute = record.minute,
                repeatDaysBitmask = record.repeatDaysBitmask,
                nowMillis = System.currentTimeMillis() + 60_000L,
            )
            AlarmScheduler.scheduleAlarm(context, record.copy(triggerAtMillis = nextMillis))
        } else if (!record.isTestAlarm) {
            AlarmMirrorStore.removeAlarm(context, record.id)
        }

        AlarmRingService.start(context, record)
    }
}
