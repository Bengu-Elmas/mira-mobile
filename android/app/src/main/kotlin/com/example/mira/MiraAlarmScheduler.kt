
package com.example.mira

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject
import java.time.ZonedDateTime

object MiraAlarmScheduler {

    private const val STORE = "mira_scheduled_alarms"

    private fun preferences(context: Context) =
        context.getSharedPreferences(
            STORE,
            Context.MODE_PRIVATE
        )

    private fun alarmManager(context: Context): AlarmManager =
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
            action = "com.example.mira.REMINDER_ALARM"
            putExtra("notificationId", id)
        }
    }

    // Calculate the next weekly occurrence
    private fun nextOccurrence(
        weekday: Int,
        hour: Int,
        minute: Int
    ): Long {

        val now = ZonedDateTime.now()

        val daysUntil =
            (weekday - now.dayOfWeek.value + 7) % 7

        var next = now.toLocalDate()
            .plusDays(daysUntil.toLong())
            .atTime(hour, minute)
            .atZone(now.zone)

        if (!next.isAfter(now)) {
            next = next.plusWeeks(1)
        }

        return next.toInstant().toEpochMilli()
    }

    // Schedule a weekly reminder
    fun schedule(
        context: Context,
        id: Int,
        title: String,
        body: String,
        weekday: Int,
        hour: Int,
        minute: Int
    ) {
        require(id >= 9 && id % 8 == weekday)
        require(title.isNotBlank())
        require(weekday in 1..7)
        require(hour in 0..23)
        require(minute in 0..59)

        val manager = alarmManager(context)

        if (
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
            !manager.canScheduleExactAlarms()
        ) {
            throw SecurityException(
                "Exact alarm permission is disabled."
            )
        }

        val triggerTime = nextOccurrence(
            weekday,
            hour,
            minute
        )

        val data = JSONObject().apply {
            put("id", id)
            put("title", title)
            put("body", body)
            put("weekday", weekday)
            put("hour", hour)
            put("minute", minute)
            put("triggerTime", triggerTime)
        }

        val intent = alarmIntent(
            context,
            id
        ).apply {
            putExtra("triggerTime", triggerTime)
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE
        )

        val saved = preferences(context)
            .edit()
            .putString(id.toString(), data.toString())
            .commit()

        check(saved) {
            "Alarm information could not be saved."
        }

        try {
            manager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerTime,
                pendingIntent
            )
        } catch (error: Exception) {
            cancel(context, id)
            throw error
        }
    }

    // Read saved alarm information
    fun getAlarm(
        context: Context,
        id: Int
    ): JSONObject? {

        val value = preferences(context)
            .getString(id.toString(), null)

        return value?.let { JSONObject(it) }
    }

    // Schedule the following week
    fun scheduleNext(
        context: Context,
        data: JSONObject
    ) {
        schedule(
            context = context,
            id = data.getInt("id"),
            title = data.getString("title"),
            body = data.getString("body"),
            weekday = data.getInt("weekday"),
            hour = data.getInt("hour"),
            minute = data.getInt("minute")
        )
    }

    // Cancel one scheduled alarm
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
            "Alarm information could not be removed."
        }
    }

    // Get all saved alarm IDs
    fun getPendingIds(
        context: Context
    ): List<Int> {
        return preferences(context)
            .all
            .keys
            .mapNotNull { it.toIntOrNull() }
            .sorted()
    }

    // Cancel all scheduled alarms
    fun cancelAll(context: Context) {

        for (id in getPendingIds(context)) {
            cancel(context, id)
        }
    }
}
