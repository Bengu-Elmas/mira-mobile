
package com.example.mira

import android.app.AlarmManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log

class MiraAlarmRestoreReceiver : BroadcastReceiver() {

    override fun onReceive(
        context: Context,
        intent: Intent
    ) {

        val supportedActions = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED
        )

        if (intent.action !in supportedActions) {
            return
        }

        val manager = context.getSystemService(
            Context.ALARM_SERVICE
        ) as AlarmManager

        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            !manager.canScheduleExactAlarms()
        ) {

            Log.w(
                "MiraAlarmRestore",
                "Exact alarm permission is disabled."
            )

            return
        }

        val weeklyIds =
            MiraAlarmScheduler.getPendingIds(context)

        var weeklyRestored = 0
        var weeklyFailed = 0

        for (id in weeklyIds) {

            try {

                val data = MiraAlarmScheduler.getAlarm(
                    context,
                    id
                ) ?: continue

                MiraAlarmScheduler.scheduleNext(
                    context,
                    data
                )

                weeklyRestored++

            } catch (error: Exception) {

                weeklyFailed++

                Log.e(
                    "MiraAlarmRestore",
                    "Unable to restore weekly alarm $id.",
                    error
                )
            }
        }

        val snoozeIds =
            MiraSnoozeScheduler.getPendingIds(context)

        var snoozeRestored = 0
        var snoozeSkipped = 0
        var snoozeFailed = 0

        for (id in snoozeIds) {

            try {

                val restored =
                    MiraSnoozeScheduler.restore(
                        context,
                        id
                    )

                if (restored) {

                    snoozeRestored++

                } else {

                    snoozeSkipped++
                }

            } catch (error: Exception) {

                snoozeFailed++

                Log.e(
                    "MiraAlarmRestore",
                    "Unable to restore snoozed alarm $id.",
                    error
                )
            }
        }

        Log.d(
            "MiraAlarmRestore",
            "Action: ${intent.action} | " +
                "Weekly restored: $weeklyRestored | " +
                "Weekly failed: $weeklyFailed | " +
                "Snooze restored: $snoozeRestored | " +
                "Snooze skipped: $snoozeSkipped | " +
                "Snooze failed: $snoozeFailed"
        )
    }
}
