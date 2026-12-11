
package com.example.mira

import android.app.NotificationManager
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.BroadcastReceiver
import android.content.Context
import android.content.IntentFilter
import io.flutter.plugin.common.EventChannel
class MainActivity : FlutterActivity() {

    private val channelName = "mira/alarm"
    private var completionEventChannel: EventChannel? = null

    private var completionReceiver: BroadcastReceiver? = null

    override fun configureFlutterEngine(
        flutterEngine: FlutterEngine
    ) {
        super.configureFlutterEngine(flutterEngine)
        configureCompletionEvents(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName
        ).setMethodCallHandler { call, result ->

            try {
                when (call.method) {

                    // MANUAL ALARM PLAYBACK
                    "playAlarm" -> {

                        val soundIndex =
                            call.argument<Int>("soundIndex")
                                ?: throw IllegalArgumentException(
                                    "Sound index is required."
                                )

                        val durationSeconds =
                            call.argument<Int>("durationSeconds")
                                ?: throw IllegalArgumentException(
                                    "Alarm duration is required."
                                )

                        require(soundIndex in 0..2) {
                            "Invalid alarm sound."
                        }

                        require(durationSeconds in listOf(15, 30, 60)) {
                            "Invalid alarm duration."
                        }

                        if (soundIndex == 2) {

                            stopCurrentAlarm()

                        } else {

                            val alarmIntent = Intent(
                                this,
                                MiraAlarmForegroundService::class.java
                            ).apply {
                                action =
                                    MiraAlarmForegroundService.ACTION_START

                                putExtra("soundIndex", soundIndex)
                                putExtra("durationSeconds", durationSeconds)
                                putExtra("title", "MIRA Alarm")
                            }

                            if (
                                Build.VERSION.SDK_INT >=
                                Build.VERSION_CODES.O
                            ) {
                                startForegroundService(alarmIntent)
                            } else {
                                startService(alarmIntent)
                            }
                        }

                        result.success(null)
                    }

                    // STOP CURRENT ALARM
                    "stopAlarm" -> {

                        stopCurrentAlarm()

                        result.success(null)
                    }

                    // CHECK ALARM PLAYBACK STATUS
                    "isAlarmPlaying" -> {

                        result.success(
                            MiraAlarmPlayer.isPlaying()
                        )
                    }

                    // SCHEDULE WEEKLY REMINDER
                    "scheduleReminder" -> {

                        val id =
                            call.argument<Int>("id")
                                ?: throw IllegalArgumentException(
                                    "Notification ID is required."
                                )

                        val title =
                            call.argument<String>("title")
                                ?: throw IllegalArgumentException(
                                    "Reminder title is required."
                                )

                        val body =
                            call.argument<String>("body")
                                ?: "It is time for your reminder."

                        val weekday =
                            call.argument<Int>("weekday")
                                ?: throw IllegalArgumentException(
                                    "Weekday is required."
                                )

                        val hour =
                            call.argument<Int>("hour")
                                ?: throw IllegalArgumentException(
                                    "Hour is required."
                                )

                        val minute =
                            call.argument<Int>("minute")
                                ?: throw IllegalArgumentException(
                                    "Minute is required."
                                )

                        MiraAlarmScheduler.schedule(
                            context = applicationContext,
                            id = id,
                            title = title,
                            body = body,
                            weekday = weekday,
                            hour = hour,
                            minute = minute
                        )

                        result.success(null)
                    }

                    // CANCEL ONE SCHEDULED REMINDER
                    "cancelReminder" -> {

                        val id =
                            call.argument<Int>("id")
                                ?: throw IllegalArgumentException(
                                    "Notification ID is required."
                                )

                        require(id >= 9 && id % 8 != 0) {
                            "Invalid notification ID."
                        }

                        MiraAlarmScheduler.cancel(
                            applicationContext,
                            id
                        )

                        if (
                            MiraAlarmForegroundService
                                .activeNotificationId == id
                        ) {
                            stopCurrentAlarm()
                        }

                        val manager = getSystemService(
                            NotificationManager::class.java
                        )

                        manager.cancel(id)

                        result.success(null)
                    }

                    // DISMISS A COMPLETED REMINDER OCCURRENCE
                    "dismissReminderOccurrence" -> {

                        val id =
                            call.argument<Int>("id")
                                ?: throw IllegalArgumentException(
                                    "Notification ID is required."
                                )

                        val occurrenceDate =
                            call.argument<String>("occurrenceDate")
                                ?: throw IllegalArgumentException(
                                    "Occurrence date is required."
                                )

                        require(id >= 9 && id % 8 != 0) {
                            "Invalid notification ID."
                        }

                        require(
                            Regex(
                                "^\\d{4}-\\d{2}-\\d{2}$"
                            ).matches(occurrenceDate)
                        ) {
                            "Invalid occurrence date."
                        }

                        dismissReminderOccurrence(
                            id,
                            occurrenceDate
                        )

                        result.success(null)
                    }

                    // GET SAVED SCHEDULED REMINDER IDS
                    "getPendingReminderIds" -> {

                        val ids =
                            MiraAlarmScheduler.getPendingIds(
                                applicationContext
                            )

                        result.success(ids)
                    }

                    // CANCEL ALL SCHEDULED REMINDERS
                    "cancelAllReminders" -> {

                        stopCurrentAlarm()

                        MiraAlarmScheduler.cancelAll(
                            applicationContext
                        )

                        val manager = getSystemService(
                            NotificationManager::class.java
                        )

                        manager.cancelAll()

                        result.success(null)
                    }

                    else -> {
                        result.notImplemented()
                    }
                }

            } catch (error: Exception) {
                result.error(
                    "ALARM_ERROR",
                    error.message,
                    null
                )
            }
        }
    }

    // DISMISS ONLY THE MATCHING REMINDER OCCURRENCE
    private fun dismissReminderOccurrence(
        id: Int,
        occurrenceDate: String
    ) {

        // Stop matching playback independently of notification visibility
        val matchingAlarm =
            MiraAlarmForegroundService.activeNotificationId == id &&
            MiraAlarmForegroundService.activeOccurrenceDate == occurrenceDate

        if (matchingAlarm) {
            stopCurrentAlarm()
        }

        val manager = getSystemService(
            NotificationManager::class.java
        )

        val matchingNotification =
            manager.activeNotifications.firstOrNull {

                it.id == id &&
                it.notification.extras.getString(
                    MiraAlarmReceiver.EXTRA_OCCURRENCE_DATE
                ) == occurrenceDate
            }

        if (matchingNotification != null) {
            manager.cancel(id)
        }

        // Keep the weekly alarm schedule unchanged.
    }

    // STOP FOREGROUND SERVICE AND ALARM PLAYER
    private fun stopCurrentAlarm() {

        stopService(
            Intent(
                this,
                MiraAlarmForegroundService::class.java
            )
        )

        MiraAlarmPlayer.stop()
    }

private fun configureCompletionEvents(
    flutterEngine: FlutterEngine
) {

    completionEventChannel = EventChannel(
        flutterEngine.dartExecutor.binaryMessenger,
        "mira/completion_events"
    )

    completionEventChannel?.setStreamHandler(
        object : EventChannel.StreamHandler {

            override fun onListen(
                arguments: Any?,
                events: EventChannel.EventSink?
            ) {

                unregisterCompletionReceiver()

                val receiver = object : BroadcastReceiver() {

                    override fun onReceive(
                        context: Context,
                        intent: Intent
                    ) {

                        if (
                            intent.action !=
                            MiraNotificationActionReceiver
                                .ACTION_COMPLETION_CHANGED
                        ) {
                            return
                        }

                        events?.success(
                            mapOf(
                                "reminderId" to
                                    intent.getIntExtra(
                                        "reminderId",
                                        -1
                                    ),
                                "occurrenceDate" to
                                    intent.getStringExtra(
                                        MiraAlarmReceiver
                                            .EXTRA_OCCURRENCE_DATE
                                    )
                            )
                        )
                    }
                }

                val filter = IntentFilter(
                    MiraNotificationActionReceiver
                        .ACTION_COMPLETION_CHANGED
                )

                if (
                    Build.VERSION.SDK_INT >=
                    Build.VERSION_CODES.TIRAMISU
                ) {
                    applicationContext.registerReceiver(
                        receiver,
                        filter,
                        Context.RECEIVER_NOT_EXPORTED
                    )
                } else {
                    applicationContext.registerReceiver(
                        receiver,
                        filter
                    )
                }

                completionReceiver = receiver
            }

            override fun onCancel(arguments: Any?) {
                unregisterCompletionReceiver()
            }
        }
    )
}

private fun unregisterCompletionReceiver() {

    completionReceiver?.let { receiver ->
        applicationContext.unregisterReceiver(receiver)
    }

    completionReceiver = null
}

override fun cleanUpFlutterEngine(
    flutterEngine: FlutterEngine
) {

    completionEventChannel?.setStreamHandler(null)

    unregisterCompletionReceiver()

    completionEventChannel = null

    super.cleanUpFlutterEngine(flutterEngine)
}

}
