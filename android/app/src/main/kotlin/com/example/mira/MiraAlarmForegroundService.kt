
package com.example.mira

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log

class MiraAlarmForegroundService : Service() {

    companion object {
        const val CHANNEL_ID = "mira_alarm_playback"
        const val NOTIFICATION_ID = 2

        const val ACTION_START =
            "com.example.mira.START_ALARM"

        const val ACTION_STOP =
            "com.example.mira.STOP_ALARM"

        var activeNotificationId: Int? = null
            private set

        var activeOccurrenceDate: String? = null
            private set
    }

    private val handler = Handler(Looper.getMainLooper())

    private val stopTask = Runnable {
        stopSelf()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int
    ): Int {

        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }

        if (intent?.action != ACTION_START) {
            stopSelf()
            return START_NOT_STICKY
        }

        val soundIndex =
            intent.getIntExtra("soundIndex", 0)

        val durationSeconds =
            intent.getIntExtra("durationSeconds", 30)

        val title =
            intent.getStringExtra("title") ?: "MIRA Alarm"

        val notificationId =
            intent.getIntExtra("notificationId", -1)

        val occurrenceDate = intent.getStringExtra(
            MiraAlarmReceiver.EXTRA_OCCURRENCE_DATE
        )

        try {

            // Ignore cancelled or completed reminders
            if (notificationId >= 9) {

                val cancelled =
                    MiraAlarmScheduler.getAlarm(
                        applicationContext,
                        notificationId
                    ) == null

                val completed =
                    occurrenceDate != null &&
                    MiraCompletionChecker.isCompleted(
                        applicationContext,
                        notificationId / 8,
                        occurrenceDate
                    )

                if (cancelled || completed) {

                    if (completed) {
                        val manager = getSystemService(
                            NotificationManager::class.java
                        )

                        val matching =
                            manager.activeNotifications.any {
                                it.id == notificationId &&
                                it.notification.extras.getString(
                                    MiraAlarmReceiver.EXTRA_OCCURRENCE_DATE
                                ) == occurrenceDate
                            }

                        if (matching) {
                            manager.cancel(notificationId)
                        }
                    }

                    if (!MiraAlarmPlayer.isPlaying()) {
                        stopSelf()
                    }

                    return START_NOT_STICKY
                }
            }

            activeNotificationId =
                notificationId.takeIf { it >= 9 }

            activeOccurrenceDate =
                if (activeNotificationId != null) {
                    occurrenceDate
                } else {
                    null
                }

            handler.removeCallbacks(stopTask)

            createNotificationChannel()

            startForeground(
                NOTIFICATION_ID,
                createNotification(title)
            )

            MiraAlarmPlayer.play(
                applicationContext,
                soundIndex,
                durationSeconds
            )

            // Silent mode
            if (soundIndex == 2) {
                stopSelf()
                return START_NOT_STICKY
            }

            handler.postDelayed(
                stopTask,
                durationSeconds * 1000L
            )

            Log.d(
                "MiraAlarmService",
                "Foreground alarm started. " +
                    "ID: $activeNotificationId, " +
                    "Date: $activeOccurrenceDate"
            )

        } catch (error: Exception) {

            Log.e(
                "MiraAlarmService",
                "Unable to start alarm.",
                error
            )

            stopSelf()
        }

        return START_NOT_STICKY
    }

    // CREATE ALARM PLAYBACK NOTIFICATION CHANNEL
    private fun createNotificationChannel() {

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {

            val channel = NotificationChannel(
                CHANNEL_ID,
                "MIRA Alarm Playback",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Controls active alarm playback"
                setSound(null, null)
                enableVibration(false)
            }

            val manager =
                getSystemService(NotificationManager::class.java)

            manager.createNotificationChannel(channel)
        }
    }

    // CREATE ACTIVE ALARM NOTIFICATION
    private fun createNotification(
        title: String
    ): Notification {

        val stopIntent = Intent(
            this,
            MiraAlarmForegroundService::class.java
        ).apply {
            action = ACTION_STOP
        }

        val stopPendingIntent = PendingIntent.getService(
            this,
            200,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE
        )

        val builder =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(this, CHANNEL_ID)
            } else {
                Notification.Builder(this)
            }

        builder
            .setSmallIcon(R.drawable.ic_mira_notification)
            .setColor(android.graphics.Color.parseColor("#64009F"))
            .setContentTitle(title)
            .setContentText("Your alarm is ringing.")
            .setCategory(Notification.CATEGORY_SERVICE)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(Notification.PRIORITY_LOW)
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_pause,
                    "Stop Alarm",
                    stopPendingIntent
                ).build()
            )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(
                Notification.FOREGROUND_SERVICE_IMMEDIATE
            )
        }

        return builder.build()
    }

    // CLEAN UP WHEN THE SERVICE STOPS
    override fun onDestroy() {

        activeNotificationId = null
        activeOccurrenceDate = null

        handler.removeCallbacks(stopTask)

        MiraAlarmPlayer.stop()

        stopForeground(STOP_FOREGROUND_REMOVE)

        Log.d(
            "MiraAlarmService",
            "Foreground alarm stopped."
        )

        super.onDestroy()
    }
}
