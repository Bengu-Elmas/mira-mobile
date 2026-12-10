import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';

class ReminderCompletionRepository {
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  // GET COMPLETED REMINDER IDS FOR A SPECIFIC DATE
  Future<Set<int>> getCompletedReminderIds(
    int userId,
    String completionDate,
  ) async {
    final db = await _databaseHelper.database;

    final rows = await db.rawQuery(
      '''
      SELECT rc.ReminderId
      FROM ReminderCompletions rc
      INNER JOIN Reminders r
        ON rc.ReminderId = r.Id
      WHERE r.UserId = ?
        AND rc.CompletionDate = ?
      ''',
      [userId, completionDate],
    );

    return rows.map((row) => row['ReminderId'] as int).toSet();
  }

  // MARK OR UNMARK A REMINDER AS COMPLETED
  Future<void> setCompleted({
    required int userId,
    required int reminderId,
    required String completionDate,
    required bool completed,
  }) async {
    final db = await _databaseHelper.database;

    await db.transaction((txn) async {
      final reminders = await txn.query(
        'Reminders',
        columns: ['Id'],
        where: 'Id = ? AND UserId = ?',
        whereArgs: [reminderId, userId],
        limit: 1,
      );

      if (reminders.isEmpty) {
        throw StateError('Reminder not found.');
      }

      if (completed) {
        await txn.insert('ReminderCompletions', {
          'ReminderId': reminderId,
          'CompletionDate': completionDate,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      } else {
        await txn.delete(
          'ReminderCompletions',
          where: 'ReminderId = ? AND CompletionDate = ?',
          whereArgs: [reminderId, completionDate],
        );
      }
    });
  }
}
