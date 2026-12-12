
package com.example.mira

import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.widget.Toast
import java.time.LocalDate

class MiraNotificationActionReceiver : BroadcastReceiver() {

    companion object {

        const val ACTION_MARK_AS_DONE =
            "com.example.mira.MARK_AS_DONE"

        const val ACTION_SNOOZE =
            "com.example.mira.SNOOZE"

        const val ACTION_COMPLETION_CHANGED =
            "com.example.mira.COMPLETION_CHANGED"

        private val pendingActions =
            mutableSetOf<Pair<Int, String>>()

        fun createMarkAsDoneIntent(
            context: Context,
            notificationId: Int,
            occurrenceDate: String
        ): PendingIntent {

            return createActionIntent(
                context,
                notificationId,
                occurrenceDate,
                ACTION_MARK_AS_DONE,
                "done"
            )
        }

        fun createSnoozeIntent(
            context: Context,
            notificationId: Int,
            occurrenceDate: String
        ): PendingIntent {

            return createActionIntent(
                context,
                notificationId,
                occurrenceDate,
                ACTION_SNOOZE,
                "snooze"
            )
        }

        private fun createActionIntent(
            context: Context,
            notificationId: Int,
            occurrenceDate: String,
            actionName: String,
            actionPath: String
        ): PendingIntent {

            val intent = Intent(
                context,
                MiraNotificationActionReceiver::class.java
            ).apply {

                action = actionName

                data = Uri.parse(
                    "mira://reminder/$notificationId/" +
                        "$occurrenceDate/$actionPath"
                )

                putExtra(
                    "notificationId",
                    notificationId
                )

                putExtra(
                    MiraAlarmReceiver.EXTRA_OCCURRENCE_DATE,
                    occurrenceDate
                )
            }

            return PendingIntent.getBroadcast(
                context,
                notificationId,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE
            )
        }
    }

    override fun onReceive(
        context: Context,
        intent: Intent
    ) {

        val action = intent.action

        if (
            action != ACTION_MARK_AS_DONE &&
            action != ACTION_SNOOZE
        ) {
            return
        }

        val notificationId = intent.getIntExtra(
            "notificationId",
            -1
        )

        val occurrenceDate = intent.getStringExtra(
            MiraAlarmReceiver.EXTRA_OCCURRENCE_DATE
        ) ?: return

        if (
            notificationId < 9 ||
            notificationId % 8 == 0
        ) {
            return
        }

        val date = try {

            LocalDate.parse(occurrenceDate)

        } catch (error: Exception) {

            return
        }

        if (
            date.dayOfWeek.value != notificationId % 8
        ) {
            return
        }

        val appContext = context.applicationContext

        if (
            !hasMatchingNotification(
                appContext,
                notificationId,
                occurrenceDate
            )
        ) {
            return
        }

        val actionKey =
            notificationId to occurrenceDate

        if (!pendingActions.add(actionKey)) {
            return
        }

        val reminderId = notificationId / 8

        val pendingResult = goAsync()

        Thread {

            val success = try {

                if (action == ACTION_MARK_AS_DONE) {

                    val completed =
                        MiraCompletionWriter.markAsDone(
                            appContext,
                            reminderId,
                            occurrenceDate
                        )

                    if (completed) {

                        try {

                            MiraSnoozeScheduler.cancelOccurrence(
                                appContext,
                                notificationId,
                                occurrenceDate
                            )

                        } catch (error: Exception) {

                            Log.e(
                                "MiraNotificationAction",
                                "Unable to cancel snoozed alarm.",
                                error
                            )
                        }
                    }

                    completed

                } else {

                    MiraSnoozeScheduler.schedule(
                        appContext,
                        notificationId,
                        occurrenceDate
                    )

                    true
                }

            } catch (error: Exception) {

                Log.e(
                    "MiraNotificationAction",
                    "Notification action failed.",
                    error
                )

                false
            }

            Handler(Looper.getMainLooper()).post {

                try {

                    if (success) {

                        dismissOccurrence(
                            appContext,
                            notificationId,
                            occurrenceDate
                        )

                        if (action == ACTION_MARK_AS_DONE) {

                            sendCompletionUpdate(
                                appContext,
                                reminderId,
                                occurrenceDate
                            )

                            Toast.makeText(
                                appContext,
                                "Reminder completed.",
                                Toast.LENGTH_SHORT
                            ).show()

                            Log.d(
                                "MiraNotificationAction",
                                "Reminder $reminderId completed " +
                                    "on $occurrenceDate."
                            )

                        } else {

                            Toast.makeText(
                                appContext,
                                "Reminder snoozed for 10 minutes.",
                                Toast.LENGTH_SHORT
                            ).show()

                            Log.d(
                                "MiraNotificationAction",
                                "Reminder $reminderId snoozed " +
                                    "on $occurrenceDate."
                            )
                        }

                    } else {

                        val message =
                            if (action == ACTION_MARK_AS_DONE) {
                                "Unable to complete reminder."
                            } else {
                                "Unable to snooze reminder."
                            }

                        Toast.makeText(
                            appContext,
                            message,
                            Toast.LENGTH_SHORT
                        ).show()
                    }

                } catch (error: Exception) {

                    Log.e(
                        "MiraNotificationAction",
                        "Unable to finalize action.",
                        error
                    )

                } finally {

                    pendingActions.remove(actionKey)

                    pendingResult.finish()
                }
            }

        }.start()
    }

    private fun sendCompletionUpdate(
        context: Context,
        reminderId: Int,
        occurrenceDate: String
    ) {

        val updateIntent = Intent(
            ACTION_COMPLETION_CHANGED
        ).apply {

            setPackage(context.packageName)

            putExtra(
                "reminderId",
                reminderId
            )

            putExtra(
                MiraAlarmReceiver.EXTRA_OCCURRENCE_DATE,
                occurrenceDate
            )
        }

        context.sendBroadcast(updateIntent)
    }

    private fun hasMatchingNotification(
        context: Context,
        notificationId: Int,
        occurrenceDate: String
    ): Boolean {

        val manager = context.getSystemService(
            NotificationManager::class.java
        )

        return manager.activeNotifications.any {

            it.id == notificationId &&
                it.notification.extras.getString(
                    MiraAlarmReceiver.EXTRA_OCCURRENCE_DATE
                ) == occurrenceDate
        }
    }

    private fun dismissOccurrence(
        context: Context,
        notificationId: Int,
        occurrenceDate: String
    ) {

        val matchingAlarm =
            MiraAlarmForegroundService.activeNotificationId ==
                notificationId &&
            MiraAlarmForegroundService.activeOccurrenceDate ==
                occurrenceDate

        if (matchingAlarm) {

            context.stopService(
                Intent(
                    context,
                    MiraAlarmForegroundService::class.java
                )
            )

            MiraAlarmPlayer.stop()
        }

        val manager = context.getSystemService(
            NotificationManager::class.java
        )

        if (
            hasMatchingNotification(
                context,
                notificationId,
                occurrenceDate
            )
        ) {

            manager.cancel(notificationId)
        }
    }
}
