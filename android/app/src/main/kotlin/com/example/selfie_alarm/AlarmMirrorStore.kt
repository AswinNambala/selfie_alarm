package com.example.selfie_alarm

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

data class AlarmRecord(
    val id: Int,
    val hour: Int,
    val minute: Int,
    val label: String,
    val repeatDaysBitmask: Int,
    val soundUri: String?,
    val vibrate: Boolean,
    val gradualVolume: Boolean,
    val triggerAtMillis: Long,
    val isTestAlarm: Boolean = false,
) {
    val isRepeating: Boolean get() = repeatDaysBitmask != 0

    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("hour", hour)
        put("minute", minute)
        put("label", label)
        put("repeatDaysBitmask", repeatDaysBitmask)
        if (soundUri != null) put("soundUri", soundUri)
        put("vibrate", vibrate)
        put("gradualVolume", gradualVolume)
        put("triggerAtMillis", triggerAtMillis)
        put("isTestAlarm", isTestAlarm)
    }

    fun toMap(): Map<String, Any?> = mapOf(
        "id" to id,
        "hour" to hour,
        "minute" to minute,
        "label" to label,
        "repeatDaysBitmask" to repeatDaysBitmask,
        "soundUri" to soundUri,
        "vibrate" to vibrate,
        "gradualVolume" to gradualVolume,
        "triggerAtMillis" to triggerAtMillis,
        "isTestAlarm" to isTestAlarm,
    )

    companion object {
        fun fromJson(obj: JSONObject): AlarmRecord = AlarmRecord(
            id = obj.getInt("id"),
            hour = obj.getInt("hour"),
            minute = obj.getInt("minute"),
            label = obj.optString("label", ""),
            repeatDaysBitmask = obj.optInt("repeatDaysBitmask", 0),
            soundUri = if (obj.has("soundUri") && !obj.isNull("soundUri")) obj.getString("soundUri") else null,
            vibrate = obj.optBoolean("vibrate", true),
            gradualVolume = obj.optBoolean("gradualVolume", true),
            triggerAtMillis = obj.optLong("triggerAtMillis", 0L),
            isTestAlarm = obj.optBoolean("isTestAlarm", false),
        )

        /**
         * Computes the next trigger timestamp strictly after [nowMillis].
         * Matches Dart's repeatDaysBitmask (bit 0 = Monday .. bit 6 = Sunday).
         */
        fun computeNextTriggerMillis(
            hour: Int,
            minute: Int,
            repeatDaysBitmask: Int,
            nowMillis: Long = System.currentTimeMillis(),
        ): Long {
            val base = Calendar.getInstance().apply {
                timeInMillis = nowMillis
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
            }

            if (repeatDaysBitmask == 0) {
                if (base.timeInMillis <= nowMillis) {
                    base.add(Calendar.DAY_OF_YEAR, 1)
                }
                return base.timeInMillis
            }

            for (offset in 0..7) {
                val candidate = (base.clone() as Calendar).apply {
                    add(Calendar.DAY_OF_YEAR, offset)
                }
                val isoWeekday = calendarDayToIso(candidate.get(Calendar.DAY_OF_WEEK))
                val bit = 1 shl (isoWeekday - 1)
                if ((repeatDaysBitmask and bit) != 0 && candidate.timeInMillis > nowMillis) {
                    return candidate.timeInMillis
                }
            }

            base.add(Calendar.DAY_OF_YEAR, 1)
            return base.timeInMillis
        }

        private fun calendarDayToIso(calendarDay: Int): Int = when (calendarDay) {
            Calendar.MONDAY -> 1
            Calendar.TUESDAY -> 2
            Calendar.WEDNESDAY -> 3
            Calendar.THURSDAY -> 4
            Calendar.FRIDAY -> 5
            Calendar.SATURDAY -> 6
            Calendar.SUNDAY -> 7
            else -> 1
        }
    }
}

/**
 * SharedPreferences-backed JSON mirror of enabled alarms and active ringing state.
 * Enables boot rescheduling and lock-screen relaunch without Dart being alive.
 */
object AlarmMirrorStore {
    private const val PREFS_NAME = "selfie_alarm_native_mirror"
    private const val KEY_ALARMS = "enabled_alarms_json"
    private const val KEY_PENDING_RINGING = "pending_ringing_json"
    private const val KEY_DEFAULT_SOUND_URI = "default_sound_uri"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun setDefaultSoundUri(context: Context, uri: String?) {
        val editor = prefs(context).edit()
        if (uri.isNullOrBlank()) {
            editor.remove(KEY_DEFAULT_SOUND_URI)
        } else {
            editor.putString(KEY_DEFAULT_SOUND_URI, uri)
        }
        editor.apply()
    }

    fun getDefaultSoundUri(context: Context): String? =
        prefs(context).getString(KEY_DEFAULT_SOUND_URI, null)

    fun saveAlarm(context: Context, record: AlarmRecord) {
        val current = getAllAlarms(context).filterNot { it.id == record.id }.toMutableList()
        current.add(record)
        writeAlarms(context, current)
    }

    fun removeAlarm(context: Context, alarmId: Int) {
        val current = getAllAlarms(context).filterNot { it.id == alarmId }
        writeAlarms(context, current)
    }

    fun getAlarm(context: Context, alarmId: Int): AlarmRecord? =
        getAllAlarms(context).firstOrNull { it.id == alarmId }

    fun getAllAlarms(context: Context): List<AlarmRecord> {
        val raw = prefs(context).getString(KEY_ALARMS, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            (0 until array.length()).map { i -> AlarmRecord.fromJson(array.getJSONObject(i)) }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun writeAlarms(context: Context, alarms: List<AlarmRecord>) {
        val array = JSONArray()
        alarms.forEach { array.put(it.toJson()) }
        prefs(context).edit().putString(KEY_ALARMS, array.toString()).apply()
    }

    fun setPendingRinging(context: Context, record: AlarmRecord, startedAtMillis: Long) {
        val json = record.toJson().apply {
            put("startedAtMillis", startedAtMillis)
        }
        prefs(context).edit().putString(KEY_PENDING_RINGING, json.toString()).apply()
    }

    fun clearPendingRinging(context: Context) {
        prefs(context).edit().remove(KEY_PENDING_RINGING).apply()
    }

    fun getPendingRingingMap(context: Context): Map<String, Any?>? {
        val raw = prefs(context).getString(KEY_PENDING_RINGING, null) ?: return null
        return try {
            val obj = JSONObject(raw)
            val record = AlarmRecord.fromJson(obj)
            record.toMap() + ("startedAtMillis" to obj.optLong("startedAtMillis", System.currentTimeMillis()))
        } catch (_: Exception) {
            null
        }
    }
}
