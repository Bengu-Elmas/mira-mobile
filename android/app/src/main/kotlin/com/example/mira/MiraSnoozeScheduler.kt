
package com.example.mira

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject
import java.time.LocalDate

object MiraSnoozeScheduler {

    const val ACTION_SNOOZE_ALARM =
        "com.example.mira.SNOOZE_ALARM"

    private const val STORE = "mira_snoozed_alarms"

    private const val SNOOZE_DURATION_MS =
        10L * 60L * 1000L

    private fun preferences(context: Context) =
        context.getSharedPreferences(
            STORE,
            Context.MODE_PRIVATE
        )

    private fun alarmManager(
        context: Context
    ): AlarmManager =
        context.getSystemService(
            Context.ALARM_SERVICE
        ) as AlarmManager

    private fun alarmIntent(
        context: Context,
        id: Int
    ): Intent {
        return Intent(
            context,
            MiraAlarmReceiver::class.java
        ).apply {
            action = ACTION_SNOOZE_ALARM
            putExtra("notificationId", id)
        }
    }

    @Synchronized
    fun schedule(
        context: Context,
        id: Int,
        occurrenceDate: String
    ) {

        require(id >= 9 && id % 8 != 0) {
            "Invalid notification ID."
        }

        val date = LocalDate.parse(occurrenceDate)

        require(date.dayOfWeek.value == id % 8) {
            "Invalid occurrence date."
        }

        check(
            MiraAlarmScheduler.getAlarm(context, id) != null
        ) {
            "Reminder schedule not found."
        }

        check(
            !MiraCompletionChecker.isCompleted(
                context,
                id / 8,
                occurrenceDate
            )
        ) {
            "Reminder is already completed."
        }

        val manager = alarmManager(context)

        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            !manager.canScheduleExactAlarms()
        ) {
            throw SecurityException(
                "Exact alarm permission is disabled."
            )
        }

        val triggerTime =
            System.currentTimeMillis() + SNOOZE_DURATION_MS

        val data = JSONObject().apply {
            put("id", id)
            put("occurrenceDate", occurrenceDate)
            put("triggerTime", triggerTime)
        }

        val saved = preferences(context)
            .edit()
            .putString(id.toString(), data.toString())
            .commit()

        check(saved) {
            "Snooze information could not be saved."
        }

        try {
            scheduleSavedAlarm(context, data)
        } catch (error: Exception) {
            cancel(context, id)
            throw error
        }
    }

    private fun scheduleSavedAlarm(
        context: Context,
        data: JSONObject
    ) {

        val id = data.getInt("id")

        val triggerTime = data.getLong("triggerTime")

        val occurrenceDate =
            data.getString("occurrenceDate")

        val intent = alarmIntent(
            context,
            id
        ).apply {
            putExtra("triggerTime", triggerTime)

            putExtra(
                MiraAlarmReceiver.EXTRA_OCCURRENCE_DATE,
                occurrenceDate
            )
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE
        )

        alarmManager(context).setExactAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            triggerTime,
            pendingIntent
        )
    }

    @Synchronized
    fun getAlarm(
        context: Context,
        id: Int
    ): JSONObject? {

        val value = preferences(context)
            .getString(id.toString(), null)

        return value?.let {
            JSONObject(it)
        }
    }

    @Synchronized
    fun cancel(
        context: Context,
        id: Int
    ) {

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            alarmIntent(context, id),
            PendingIntent.FLAG_NO_CREATE or
                PendingIntent.FLAG_IMMUTABLE
        )

        if (pendingIntent != null) {
            alarmManager(context).cancel(pendingIntent)
            pendingIntent.cancel()
        }

        val removed = preferences(context)
            .edit()
            .remove(id.toString())
            .commit()

        check(removed) {
            "Snooze information could not be removed."
        }
    }

    @Synchronized
    fun cancelOccurrence(
        context: Context,
        id: Int,
        occurrenceDate: String
    ) {

        val data = getAlarm(context, id) ?: return

        if (
            data.getString("occurrenceDate") ==
            occurrenceDate
        ) {
            cancel(context, id)
        }
    }

    @Synchronized
    fun getPendingIds(
        context: Context
    ): List<Int> {

        return preferences(context)
            .all
            .keys
            .mapNotNull { it.toIntOrNull() }
            .sorted()
    }

    @Synchronized
    fun cancelAll(context: Context) {

        for (id in getPendingIds(context)) {
            cancel(context, id)
        }
    }

    @Synchronized
    fun restore(
        context: Context,
        id: Int
    ): Boolean {

        val data = getAlarm(context, id)
            ?: return false

        val occurrenceDate =
            data.getString("occurrenceDate")

        if (
            MiraAlarmScheduler.getAlarm(context, id) == null ||
            MiraCompletionChecker.isCompleted(
                context,
                id / 8,
                occurrenceDate
            )
        ) {
            cancel(context, id)
            return false
        }

        scheduleSavedAlarm(context, data)

        return true
    }
}
