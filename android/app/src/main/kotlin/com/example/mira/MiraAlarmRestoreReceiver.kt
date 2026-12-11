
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

        // Check exact alarm permission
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

        val ids = MiraAlarmScheduler.getPendingIds(context)

        var restored = 0
        var failed = 0

        // Restore all saved weekly alarms
        for (id in ids) {
            try {
                val data = MiraAlarmScheduler.getAlarm(
                    context,
                    id
                ) ?: continue

                MiraAlarmScheduler.scheduleNext(
                    context,
                    data
                )

                restored++

            } catch (error: Exception) {
                failed++

                Log.e(
                    "MiraAlarmRestore",
                    "Unable to restore alarm $id.",
                    error
                )
            }
        }

        Log.d(
            "MiraAlarmRestore",
            "Action: ${intent.action} | " +
                "Restored: $restored | Failed: $failed"
        )
    }
}
