package com.example.selfie_alarm

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

class AlarmRingService : Service() {
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private val handler = Handler(Looper.getMainLooper())

    private var currentAlarmId: Int = -1
    private var currentLabel: String = ""
    private var currentHour: Int = 0
    private var currentMinute: Int = 0

    private val autoStopRunnable = Runnable {
        postMissedAlarmNotification()
        stopRingingInternal()
    }

    private var volumeRampStep = 0
    private val volumeRampRunnable = object : Runnable {
        override fun run() {
            val player = mediaPlayer ?: return
            volumeRampStep++
            val volume = (volumeRampStep / 30f).coerceIn(0.1f, 1.0f)
            try {
                player.setVolume(volume, volume)
            } catch (_: IllegalStateException) {
                return
            }
            if (volume < 1.0f) {
                handler.postDelayed(this, 1_000L)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP_RINGING) {
            stopRingingInternal()
            return START_NOT_STICKY
        }

        val alarmId = intent?.getIntExtra(AlarmScheduler.EXTRA_ALARM_ID, -1) ?: -1
        if (alarmId == -1) {
            stopSelf()
            return START_NOT_STICKY
        }

        val label = intent?.getStringExtra(AlarmScheduler.EXTRA_ALARM_LABEL) ?: ""
        val hour = intent?.getIntExtra(AlarmScheduler.EXTRA_ALARM_HOUR, 7) ?: 7
        val minute = intent?.getIntExtra(AlarmScheduler.EXTRA_ALARM_MINUTE, 0) ?: 0
        val repeatMask = intent?.getIntExtra(AlarmScheduler.EXTRA_ALARM_REPEAT_MASK, 0) ?: 0
        val soundUri = intent?.getStringExtra(AlarmScheduler.EXTRA_ALARM_SOUND_URI)
        val vibrate = intent?.getBooleanExtra(AlarmScheduler.EXTRA_ALARM_VIBRATE, true) ?: true
        val gradualVolume = intent?.getBooleanExtra(AlarmScheduler.EXTRA_ALARM_GRADUAL_VOLUME, true) ?: true
        val isTest = intent?.getBooleanExtra(AlarmScheduler.EXTRA_ALARM_IS_TEST, false) ?: false

        currentAlarmId = alarmId
        currentLabel = label
        currentHour = hour
        currentMinute = minute

        val startedAt = System.currentTimeMillis()
        AlarmMirrorStore.setPendingRinging(
            this,
            AlarmRecord(
                id = alarmId,
                hour = hour,
                minute = minute,
                label = label,
                repeatDaysBitmask = repeatMask,
                soundUri = soundUri,
                vibrate = vibrate,
                gradualVolume = gradualVolume,
                triggerAtMillis = startedAt,
                isTestAlarm = isTest,
            ),
            startedAt,
        )

        ensureNotificationChannels()
        val notification = buildRingingNotification(alarmId, label, hour, minute)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                RINGING_NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
        } else {
            startForeground(RINGING_NOTIFICATION_ID, notification)
        }

        acquireWakeLock()
        startAudio(soundUri, gradualVolume)
        if (vibrate) {
            startVibration()
        }

        // Launch RingActivity directly as well for unlocked/active screen cases.
        try {
            startActivity(buildRingActivityIntent(alarmId))
        } catch (_: Exception) {
            // Full-screen intent notification handles background/locked launch.
        }

        handler.removeCallbacks(autoStopRunnable)
        handler.postDelayed(autoStopRunnable, AUTO_STOP_TIMEOUT_MS)

        return START_NOT_STICKY
    }

    private fun acquireWakeLock() {
        releaseWakeLock()
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "selfie_alarm:AlarmRingWakeLock",
        ).apply {
            setReferenceCounted(false)
            acquire(AUTO_STOP_TIMEOUT_MS + 15_000L)
        }
    }

    private fun releaseWakeLock() {
        wakeLock?.let {
            if (it.isHeld) it.release()
        }
        wakeLock = null
    }

    private fun startAudio(soundUriString: String?, gradualVolume: Boolean) {
        stopAudio()
        val primaryUri: Uri = resolveAlarmUri(soundUriString)
        val fallbackUri: Uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)

        if (!tryStartPlayer(primaryUri, gradualVolume) && primaryUri != fallbackUri) {
            tryStartPlayer(fallbackUri, gradualVolume)
        }
    }

    private fun tryStartPlayer(uri: Uri, gradualVolume: Boolean): Boolean {
        val player = MediaPlayer()
        return try {
            player.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            player.setDataSource(this, uri)
            player.isLooping = true
            player.prepare()
            if (gradualVolume) {
                volumeRampStep = 3
                player.setVolume(0.1f, 0.1f)
                player.start()
                handler.postDelayed(volumeRampRunnable, 1_000L)
            } else {
                player.setVolume(1.0f, 1.0f)
                player.start()
            }
            mediaPlayer = player
            true
        } catch (_: Exception) {
            player.release()
            false
        }
    }

    private fun resolveAlarmUri(soundUriString: String?): Uri {
        // 1. Per-alarm custom ringtone always takes priority.
        if (!soundUriString.isNullOrBlank() && soundUriString.contains("://")) {
            return Uri.parse(soundUriString)
        }
        // 2. Otherwise use the global default ringtone configured in Settings.
        val globalDefault = AlarmMirrorStore.getDefaultSoundUri(this)
        if (!globalDefault.isNullOrBlank() && globalDefault.contains("://")) {
            return Uri.parse(globalDefault)
        }
        // 3. System default alarm tone.
        return RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
    }

    private fun stopAudio() {
        handler.removeCallbacks(volumeRampRunnable)
        mediaPlayer?.let {
            try {
                if (it.isPlaying) it.stop()
            } catch (_: IllegalStateException) {
            }
            it.release()
        }
        mediaPlayer = null
    }

    private fun startVibration() {
        stopVibration()
        val vib = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            manager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        vibrator = vib
        if (vib.hasVibrator()) {
            val pattern = longArrayOf(0, 600, 400, 600, 800)
            vib.vibrate(VibrationEffect.createWaveform(pattern, 0))
        }
    }

    private fun stopVibration() {
        vibrator?.cancel()
        vibrator = null
    }

    private fun stopRingingInternal() {
        handler.removeCallbacks(autoStopRunnable)
        stopAudio()
        stopVibration()
        releaseWakeLock()
        AlarmMirrorStore.clearPendingRinging(this)
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun buildRingActivityIntent(alarmId: Int): Intent {
        return Intent(this, RingActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(AlarmScheduler.EXTRA_ALARM_ID, alarmId)
        }
    }

    private fun buildRingingNotification(
        alarmId: Int,
        label: String,
        hour: Int,
        minute: Int,
    ): Notification {
        val fullScreenPendingIntent = PendingIntent.getActivity(
            this,
            alarmId,
            buildRingActivityIntent(alarmId),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val timeText = String.format("%02d:%02d", hour, minute)
        val title = if (label.isBlank()) "Alarm · $timeText" else "$label · $timeText"

        return Notification.Builder(this, CHANNEL_RINGING)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText("Take a selfie to turn off the alarm")
            .setCategory(Notification.CATEGORY_ALARM)
            .setOngoing(true)
            .setAutoCancel(false)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(fullScreenPendingIntent)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .build()
    }

    private fun postMissedAlarmNotification() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val openAppIntent = PendingIntent.getActivity(
            this,
            MISSED_NOTIFICATION_ID,
            Intent(this, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val timeText = String.format("%02d:%02d", currentHour, currentMinute)
        val body = if (currentLabel.isBlank()) {
            "Missed alarm at $timeText"
        } else {
            "Missed \"$currentLabel\" alarm at $timeText"
        }

        val notification = Notification.Builder(this, CHANNEL_MISSED)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle("Missed alarm")
            .setContentText(body)
            .setAutoCancel(true)
            .setContentIntent(openAppIntent)
            .build()
        manager.notify(MISSED_NOTIFICATION_ID + currentAlarmId, notification)
    }

    private fun ensureNotificationChannels() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val ringingChannel = NotificationChannel(
            CHANNEL_RINGING,
            "Ringing Alarms",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Full-screen alarm notifications while ringing"
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setSound(null, null) // Audio is played by AlarmRingService on USAGE_ALARM
            enableVibration(false)
            setBypassDnd(true)
        }
        val missedChannel = NotificationChannel(
            CHANNEL_MISSED,
            "Missed Alarms",
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = "Notifications posted if an alarm times out after 5 minutes"
        }
        manager.createNotificationChannel(ringingChannel)
        manager.createNotificationChannel(missedChannel)
    }

    override fun onDestroy() {
        handler.removeCallbacks(autoStopRunnable)
        stopAudio()
        stopVibration()
        releaseWakeLock()
        super.onDestroy()
    }

    companion object {
        const val CHANNEL_RINGING = "selfie_alarm_ringing_channel"
        const val CHANNEL_MISSED = "selfie_alarm_missed_channel"
        const val RINGING_NOTIFICATION_ID = 4001
        const val MISSED_NOTIFICATION_ID = 5000
        const val AUTO_STOP_TIMEOUT_MS = 5 * 60 * 1000L
        const val ACTION_STOP_RINGING = "com.example.selfie_alarm.ACTION_STOP_RINGING"

        fun start(context: Context, record: AlarmRecord) {
            val intent = Intent(context, AlarmRingService::class.java).apply {
                putExtra(AlarmScheduler.EXTRA_ALARM_ID, record.id)
                putExtra(AlarmScheduler.EXTRA_ALARM_LABEL, record.label)
                putExtra(AlarmScheduler.EXTRA_ALARM_HOUR, record.hour)
                putExtra(AlarmScheduler.EXTRA_ALARM_MINUTE, record.minute)
                putExtra(AlarmScheduler.EXTRA_ALARM_REPEAT_MASK, record.repeatDaysBitmask)
                putExtra(AlarmScheduler.EXTRA_ALARM_SOUND_URI, record.soundUri)
                putExtra(AlarmScheduler.EXTRA_ALARM_VIBRATE, record.vibrate)
                putExtra(AlarmScheduler.EXTRA_ALARM_GRADUAL_VOLUME, record.gradualVolume)
                putExtra(AlarmScheduler.EXTRA_ALARM_IS_TEST, record.isTestAlarm)
            }
            context.startForegroundService(intent)
        }

        fun stop(context: Context) {
            val intent = Intent(context, AlarmRingService::class.java).apply {
                action = ACTION_STOP_RINGING
            }
            context.startService(intent)
        }
    }
}
