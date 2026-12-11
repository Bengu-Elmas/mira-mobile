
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

        const val ACTION_COMPLETION_CHANGED =
            "com.example.mira.COMPLETION_CHANGED"

        fun createMarkAsDoneIntent(
            context: Context,
            notificationId: Int,
            occurrenceDate: String
        ): PendingIntent {

            val intent = Intent(
                context,
                MiraNotificationActionReceiver::class.java
            ).apply {

                action = ACTION_MARK_AS_DONE

                data = Uri.parse(
                    "mira://reminder/$notificationId/$occurrenceDate/done"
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

        if (intent.action != ACTION_MARK_AS_DONE) {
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

        if (date.dayOfWeek.value != notificationId % 8) {
            return
        }

        val reminderId = notificationId / 8

        val appContext = context.applicationContext

        val pendingResult = goAsync()

        Thread {

            val completed = try {

                MiraCompletionWriter.markAsDone(
                    appContext,
                    reminderId,
                    occurrenceDate
                )

            } catch (error: Exception) {

                Log.e(
                    "MiraNotificationAction",
                    "Unable to complete reminder.",
                    error
                )

                false
            }

            Handler(Looper.getMainLooper()).post {

                try {

                    if (completed) {

                        dismissOccurrence(
                            appContext,
                            notificationId,
                            occurrenceDate
                        )

                        val updateIntent = Intent(
                            ACTION_COMPLETION_CHANGED
                        ).apply {

                            setPackage(appContext.packageName)

                            putExtra(
                                "reminderId",
                                reminderId
                            )

                            putExtra(
                                MiraAlarmReceiver.EXTRA_OCCURRENCE_DATE,
                                occurrenceDate
                            )
                        }

                        appContext.sendBroadcast(updateIntent)

                        Log.d(
                            "MiraNotificationAction",
                            "Reminder $reminderId completed " +
                                "on $occurrenceDate."
                        )

                        Toast.makeText(
                            appContext,
                            "Reminder completed.",
                            Toast.LENGTH_SHORT
                        ).show()

                    } else {

                        Toast.makeText(
                            appContext,
                            "Unable to complete reminder.",
                            Toast.LENGTH_SHORT
                        ).show()
                    }

                } catch (error: Exception) {

                    Log.e(
                        "MiraNotificationAction",
                        "Completion action failed.",
                        error
                    )

                } finally {

                    pendingResult.finish()
                }
            }

        }.start()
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

        val matchingNotification =
            manager.activeNotifications.any {

                it.id == notificationId &&
                it.notification.extras.getString(
                    MiraAlarmReceiver.EXTRA_OCCURRENCE_DATE
                ) == occurrenceDate
            }

        if (matchingNotification) {

            manager.cancel(notificationId)
        }
    }
}
