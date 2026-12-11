
package com.example.mira

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import java.time.LocalDate

object MiraCompletionWriter {

    fun markAsDone(
        context: Context,
        reminderId: Int,
        occurrenceDate: String
    ): Boolean {

        require(reminderId > 0) {
            "Invalid reminder ID."
        }

        val date = LocalDate.parse(occurrenceDate)

        val weekday = date.dayOfWeek.value

        val databaseFile = context.getDatabasePath(
            "mira.db"
        )

        if (!databaseFile.exists()) {
            return false
        }

        SQLiteDatabase.openDatabase(
            databaseFile.absolutePath,
            null,
            SQLiteDatabase.OPEN_READWRITE
        ).use { db ->

            db.setForeignKeyConstraintsEnabled(true)

            db.beginTransaction()

            try {

                val validReminder = db.rawQuery(
                    """
                    SELECT 1
                    FROM Reminders r
                    INNER JOIN ReminderDays rd
                        ON r.Id = rd.ReminderId
                    WHERE r.Id = ?
                        AND rd.DayOfWeek = ?
                    LIMIT 1
                    """.trimIndent(),
                    arrayOf(
                        reminderId.toString(),
                        weekday.toString()
                    )
                ).use { cursor ->
                    cursor.moveToFirst()
                }

                if (!validReminder) {
                    return false
                }

                val values = ContentValues().apply {
                    put("ReminderId", reminderId)
                    put("CompletionDate", occurrenceDate)
                }

                db.insertWithOnConflict(
                    "ReminderCompletions",
                    null,
                    values,
                    SQLiteDatabase.CONFLICT_IGNORE
                )

                val completed = db.rawQuery(
                    """
                    SELECT 1
                    FROM ReminderCompletions
                    WHERE ReminderId = ?
                        AND CompletionDate = ?
                    LIMIT 1
                    """.trimIndent(),
                    arrayOf(
                        reminderId.toString(),
                        occurrenceDate
                    )
                ).use { cursor ->
                    cursor.moveToFirst()
                }

                if (completed) {
                    db.setTransactionSuccessful()
                }

                return completed

            } finally {
                db.endTransaction()
            }
        }
    }
}
