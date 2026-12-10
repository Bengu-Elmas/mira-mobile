import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/reminder.dart';

class ReminderRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // CREATE
  Future<int> createReminder(Reminder reminder, List<int> days) async {
    final validDays = _normalizeDays(days);
    final db = await _dbHelper.database;

    return db.transaction((txn) async {
      final data = reminder.toMap()
        ..remove('Id')
        ..remove('CreatedAt')
        ..remove('UpdatedAt');

      final reminderId = await txn.insert('Reminders', data);

      await _insertReminderDays(txn, reminderId, validDays);

      return reminderId;
    });
  }

  // READ ALL
  Future<List<Reminder>> getReminders(int userId, {int? categoryId}) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'Reminders',
      where: categoryId == null
          ? 'UserId = ?'
          : 'UserId = ? AND CategoryId = ?',
      whereArgs: [userId, ?categoryId],
      orderBy: 'ReminderTime ASC, Id ASC',
    );

    return result.map(Reminder.fromMap).toList();
  }

  // READ BY ID
  Future<Reminder?> getReminderById(int reminderId, int userId) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'Reminders',
      where: 'Id = ? AND UserId = ?',
      whereArgs: [reminderId, userId],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return Reminder.fromMap(result.first);
  }

  // READ REPEAT DAYS
  Future<List<int>> getReminderDays(int reminderId, int userId) async {
    final db = await _dbHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT RD.DayOfWeek
      FROM ReminderDays RD
      INNER JOIN Reminders R
        ON RD.ReminderId = R.Id
      WHERE RD.ReminderId = ?
        AND R.UserId = ?
      ORDER BY RD.DayOfWeek ASC
      ''',
      [reminderId, userId],
    );

    return result.map((row) => row['DayOfWeek'] as int).toList();
  }

  // READ REMINDERS FOR A SPECIFIC DAY
  Future<List<Reminder>> getRemindersForDay(int userId, int dayOfWeek) async {
    if (dayOfWeek < 1 || dayOfWeek > 7) {
      throw ArgumentError('Invalid day of week.');
    }

    final db = await _dbHelper.database;

    final result = await db.rawQuery(
      '''
      SELECT R.*
      FROM Reminders R
      INNER JOIN ReminderDays RD
        ON R.Id = RD.ReminderId
      WHERE R.UserId = ?
        AND RD.DayOfWeek = ?
      ORDER BY R.ReminderTime ASC, R.Id ASC
      ''',
      [userId, dayOfWeek],
    );

    return result.map(Reminder.fromMap).toList();
  }

  // UPDATE
  Future<int> updateReminder(Reminder reminder, List<int> days) async {
    final reminderId = reminder.id;

    if (reminderId == null) {
      throw ArgumentError('Reminder ID is required.');
    }

    final validDays = _normalizeDays(days);
    final db = await _dbHelper.database;

    return db.transaction((txn) async {
      final updatedRows = await txn.rawUpdate(
        '''
        UPDATE Reminders
        SET CategoryId = ?,
            Name = ?,
            ReminderTime = ?,
            Description = ?,
            UpdatedAt = CURRENT_TIMESTAMP
        WHERE Id = ? AND UserId = ?
        ''',
        [
          reminder.categoryId,
          reminder.name,
          reminder.reminderTime,
          reminder.description,
          reminderId,
          reminder.userId,
        ],
      );

      if (updatedRows == 0) {
        return 0;
      }

      await txn.delete(
        'ReminderDays',
        where: 'ReminderId = ?',
        whereArgs: [reminderId],
      );

      await _insertReminderDays(txn, reminderId, validDays);

      return updatedRows;
    });
  }

  // DELETE
  Future<int> deleteReminder(int reminderId, int userId) async {
    final db = await _dbHelper.database;

    return db.delete(
      'Reminders',
      where: 'Id = ? AND UserId = ?',
      whereArgs: [reminderId, userId],
    );
  }

  // VALIDATE AND NORMALIZE REPEAT DAYS
  List<int> _normalizeDays(List<int> days) {
    if (days.isEmpty) {
      throw ArgumentError('At least one repeat day is required.');
    }

    if (days.any((day) => day < 1 || day > 7)) {
      throw ArgumentError('Invalid repeat day.');
    }

    return days.toSet().toList()..sort();
  }

  // INSERT REPEAT DAYS
  Future<void> _insertReminderDays(
    Transaction txn,
    int reminderId,
    List<int> days,
  ) async {
    for (final day in days) {
      await txn.insert('ReminderDays', {
        'ReminderId': reminderId,
        'DayOfWeek': day,
      });
    }
  }
}
