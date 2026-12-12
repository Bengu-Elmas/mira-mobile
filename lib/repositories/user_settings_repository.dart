import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/user_settings.dart';

class UserSettingsRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // READ (null if the user has no settings row)
  Future<UserSettings?> getSettings(int userId) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'UserSettings',
      where: 'UserId = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return UserSettings.fromMap(result.first);
  }

  // SAVE (update the row, or create it if it is missing)
  Future<void> saveSettings(UserSettings settings) async {
    final db = await _dbHelper.database;

    await db.insert(
      'UserSettings',
      settings.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
