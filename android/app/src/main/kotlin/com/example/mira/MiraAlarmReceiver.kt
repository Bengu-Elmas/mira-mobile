
package com.example.mira

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.util.Log
import org.json.JSONObject
import java.time.Instant
import java.time.ZoneId

class MiraAlarmReceiver : BroadcastReceiver() {

    companion object {

        const val CHANNEL_ID =
            "mira_reminder_alerts"

        const val EXTRA_OCCURRENCE_DATE =
            "mira.occurrence_date"

        const val ACTION_WEEKLY_ALARM =
            "com.example.mira.REMINDER_ALARM"
    }

    override fun onReceive(
        context: Context,
        intent: Intent
    ) {

        val action = intent.action

        if (
            action != ACTION_WEEKLY_ALARM &&
            action != MiraSnoozeScheduler.ACTION_SNOOZE_ALARM
        ) {
            return
        }

        val id = intent.getIntExtra(
            "notificationId",
            -1
        )

        if (id < 9 || id % 8 == 0) return

        val triggerTime = intent.getLongExtra(
            "triggerTime",
            -1L
        )

        if (triggerTime <= 0L) return

        try {

            val isSnoozed =
                action == MiraSnoozeScheduler.ACTION_SNOOZE_ALARM

            val data: JSONObject

            val occurrenceDate: String

            if (isSnoozed) {

                val snoozeData =
                    MiraSnoozeScheduler.getAlarm(
                        context,
                        id
                    ) ?: return

                if (
                    triggerTime !=
                    snoozeData.getLong("triggerTime")
                ) {
                    return
                }

                occurrenceDate =
                    snoozeData.getString("occurrenceDate")

                val intentDate = intent.getStringExtra(
                    EXTRA_OCCURRENCE_DATE
                )

                if (intentDate != occurrenceDate) {
                    return
                }

                MiraSnoozeScheduler.cancel(
                    context,
                    id
                )

                data = MiraAlarmScheduler.getAlarm(
                    context,
                    id
                ) ?: return

            } else {

                data = MiraAlarmScheduler.getAlarm(
                    context,
                    id
                ) ?: return

                if (
                    triggerTime !=
                    data.getLong("triggerTime")
                ) {
                    return
                }

                occurrenceDate = Instant
                    .ofEpochMilli(triggerTime)
                    .atZone(ZoneId.systemDefault())
                    .toLocalDate()
                    .toString()

                try {

                    MiraAlarmScheduler.scheduleNext(
                        context,
                        data
                    )

                } catch (error: Exception) {

                    Log.e(
                        "MiraAlarmReceiver",
                        "Unable to schedule next occurrence.",
                        error
                    )
                }
            }

            val reminderId = id / 8

            val title = data.getString("title")

            val body = data.getString("body")

            val alreadyCompleted =
                MiraCompletionChecker.isCompleted(
                    context,
                    reminderId,
                    occurrenceDate
                )

            if (alreadyCompleted) {

                Log.d(
                    "MiraAlarmReceiver",
                    "Reminder $reminderId already completed " +
                        "on $occurrenceDate. Alarm skipped."
                )

                return
            }

            if (
                Build.VERSION.SDK_INT >=
                    Build.VERSION_CODES.TIRAMISU &&
                context.checkSelfPermission(
                    Manifest.permission.POST_NOTIFICATIONS
                ) != PackageManager.PERMISSION_GRANTED
            ) {
                return
            }

            val manager = context.getSystemService(
                NotificationManager::class.java
            )

            if (
                Build.VERSION.SDK_INT >=
                    Build.VERSION_CODES.N &&
                !manager.areNotificationsEnabled()
            ) {
                return
            }

            createNotificationChannel(manager)

            if (
                Build.VERSION.SDK_INT >=
                    Build.VERSION_CODES.O &&
                manager.getNotificationChannel(CHANNEL_ID)
                    ?.importance ==
                    NotificationManager.IMPORTANCE_NONE
            ) {
                return
            }

            val preferences = readPreferences(context)

            val soundIndex = preferences
                .optInt("sound", 0)
                .coerceIn(0, 2)

            val durationIndex = preferences
                .optInt("duration", 1)
                .coerceIn(0, 2)

            val keepVisible = preferences.optBoolean(
                "keep",
                true
            )

            val durationSeconds = when (durationIndex) {
                0 -> 15
                1 -> 30
                2 -> 60
                else -> 30
            }

            showNotification(
                context = context,
                manager = manager,
                id = id,
                title = title,
                body = body,
                occurrenceDate = occurrenceDate,
                keepVisible = keepVisible
            )

            if (soundIndex != 2) {

                startAlarm(
                    context = context,
                    notificationId = id,
                    title = title,
                    soundIndex = soundIndex,
                    durationSeconds = durationSeconds,
                    occurrenceDate = occurrenceDate
                )
            }

            Log.d(
                "MiraAlarmReceiver",
                "Reminder triggered. ID: $id, " +
                    "Date: $occurrenceDate, " +
                    "Snoozed: $isSnoozed, " +
                    "Sound: $soundIndex, " +
                    "Duration: $durationSeconds, " +
                    "Keep visible: $keepVisible"
            )

        } catch (error: Exception) {

            Log.e(
                "MiraAlarmReceiver",
                "Reminder execution failed.",
                error
            )
        }
    }

    private fun readPreferences(
        context: Context
    ): JSONObject {

        return try {

            val store = context.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )

            val value = store.getString(
                "flutter.mira.preferences.v1",
                "{}"
            ) ?: "{}"

            JSONObject(value)

        } catch (error: Exception) {

            Log.e(
                "MiraAlarmReceiver",
                "Unable to read preferences.",
                error
            )

            JSONObject()
        }
    }

    private fun createNotificationChannel(
        manager: NotificationManager
    ) {

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {

            val channel = NotificationChannel(
                CHANNEL_ID,
                "MIRA Reminder Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {

                description = "Scheduled reminder alerts"

                setSound(null, null)

                enableVibration(true)

                lockscreenVisibility =
                    Notification.VISIBILITY_PRIVATE
            }

            manager.createNotificationChannel(channel)
        }
    }
    private fun showNotification(
        context: Context,
        manager: NotificationManager,
        id: Int,
        title: String,
        body: String,
        occurrenceDate: String,
        keepVisible: Boolean
    ) {

        val openIntent = Intent(
            context,
            MainActivity::class.java
        ).apply {

            flags =
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
        }

        val openPendingIntent = PendingIntent.getActivity(
            context,
            id,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE
        )

        val builder =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {

                Notification.Builder(
                    context,
                    CHANNEL_ID
                )

            } else {

                Notification.Builder(context)
            }

        val extras = Bundle().apply {

            putString(
                EXTRA_OCCURRENCE_DATE,
                occurrenceDate
            )
        }

        val markAsDoneIntent =
            MiraNotificationActionReceiver.createMarkAsDoneIntent(
                context,
                id,
                occurrenceDate
            )

        val snoozeIntent =
            MiraNotificationActionReceiver.createSnoozeIntent(
                context,
                id,
                occurrenceDate
            )

        val markAsDoneActionBuilder =
            Notification.Action.Builder(
                R.drawable.ic_mira_notification,
                "Mark as Done",
                markAsDoneIntent
            )

        val snoozeActionBuilder =
            Notification.Action.Builder(
                R.drawable.ic_mira_notification,
                "Snooze (10 min)",
                snoozeIntent
            )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {

            markAsDoneActionBuilder
                .setAuthenticationRequired(true)

            snoozeActionBuilder
                .setAuthenticationRequired(true)
        }

        val markAsDoneAction =
            markAsDoneActionBuilder.build()

        val snoozeAction =
            snoozeActionBuilder.build()

        val notification = builder
            .setSmallIcon(R.drawable.ic_mira_notification)
            .setColor(android.graphics.Color.parseColor("#64009F"))
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(
                Notification.BigTextStyle()
                    .bigText(body)
            )
            .setCategory(Notification.CATEGORY_REMINDER)
            .setPriority(Notification.PRIORITY_HIGH)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setContentIntent(openPendingIntent)
            .setOngoing(keepVisible)
            .setAutoCancel(!keepVisible)
            .addExtras(extras)
            .addAction(markAsDoneAction)
            .addAction(snoozeAction)
            .build()

        manager.notify(id, notification)
    }



    private fun startAlarm(
        context: Context,
        notificationId: Int,
        title: String,
        soundIndex: Int,
        durationSeconds: Int,
        occurrenceDate: String
    ) {

        val alarmIntent = Intent(
            context,
            MiraAlarmForegroundService::class.java
        ).apply {

            action =
                MiraAlarmForegroundService.ACTION_START

            putExtra("notificationId", notificationId)
            putExtra("title", title)
            putExtra("soundIndex", soundIndex)
            putExtra("durationSeconds", durationSeconds)

            putExtra(
                EXTRA_OCCURRENCE_DATE,
                occurrenceDate
            )
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {

            context.startForegroundService(alarmIntent)

        } else {

            context.startService(alarmIntent)
        }
    }
}
