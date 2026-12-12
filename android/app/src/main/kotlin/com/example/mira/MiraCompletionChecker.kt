
package com.example.mira

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.util.Log

object MiraCompletionChecker {

    fun isCompleted(
        context: Context,
        reminderId: Int,
        occurrenceDate: String
    ): Boolean {

        val databaseFile =
            context.getDatabasePath("mira.db")

        if (!databaseFile.exists()) {
            return false
        }

        return try {

            SQLiteDatabase.openDatabase(
                databaseFile.absolutePath,
                null,
                SQLiteDatabase.OPEN_READONLY
            ).use { database ->

                database.rawQuery(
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
            }

        } catch (error: Exception) {

            Log.e(
                "MiraCompletionChecker",
                "Unable to check reminder completion.",
                error
            )

            false
        }
    }
}
