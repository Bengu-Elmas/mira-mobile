import 'package:sqflite/sqflite.dart';

import '../database/database_helper.dart';
import '../models/medical_info.dart';

// Reads and writes the MedicalConditions, Allergies and MedicalDetails tables.
class MedicalInfoRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // ---------- CONDITIONS ----------

  // CREATE
  Future<int> createCondition(MedicalCondition condition) async {
    final db = await _dbHelper.database;

    final data = condition.toMap()..remove('Id');

    return db.insert('MedicalConditions', data);
  }

  // READ ALL (in the order they were added)
  Future<List<MedicalCondition>> getConditions(int userId) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'MedicalConditions',
      where: 'UserId = ?',
      whereArgs: [userId],
      orderBy: 'Id ASC',
    );

    return result.map(MedicalCondition.fromMap).toList();
  }

  // DELETE
  Future<int> deleteCondition(int conditionId, int userId) async {
    final db = await _dbHelper.database;

    return db.delete(
      'MedicalConditions',
      where: 'Id = ? AND UserId = ?',
      whereArgs: [conditionId, userId],
    );
  }

  // ---------- ALLERGIES ----------

  // CREATE
  Future<int> createAllergy(Allergy allergy) async {
    final db = await _dbHelper.database;

    final data = allergy.toMap()..remove('Id');

    return db.insert('Allergies', data);
  }

  // READ ALL (drug and food together, in the order they were added)
  Future<List<Allergy>> getAllergies(int userId) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'Allergies',
      where: 'UserId = ?',
      whereArgs: [userId],
      orderBy: 'Id ASC',
    );

    return result.map(Allergy.fromMap).toList();
  }

  // DELETE
  Future<int> deleteAllergy(int allergyId, int userId) async {
    final db = await _dbHelper.database;

    return db.delete(
      'Allergies',
      where: 'Id = ? AND UserId = ?',
      whereArgs: [allergyId, userId],
    );
  }

  // ---------- DETAILS (hearing, eyesight) ----------

  // READ (returns empty details if the user has no row yet)
  Future<MedicalDetails> getDetails(int userId) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'MedicalDetails',
      where: 'UserId = ?',
      whereArgs: [userId],
      limit: 1,
    );

    if (result.isEmpty) {
      return MedicalDetails(userId: userId);
    }

    return MedicalDetails.fromMap(result.first);
  }

  // CREATE OR UPDATE (UserId is the primary key, so there is one row per user)
  Future<void> saveDetails(MedicalDetails details) async {
    final db = await _dbHelper.database;

    await db.insert(
      'MedicalDetails',
      details.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------- EVERYTHING ----------

  // READ ALL MEDICAL INFO
  Future<MedicalInfo> getMedicalInfo(int userId) async {
    return MedicalInfo(
      conditions: await getConditions(userId),
      allergies: await getAllergies(userId),
      details: await getDetails(userId),
    );
  }

  // REPLACE ALL (used by the Edit My Information form).
  // Runs in one transaction, so a failed save changes nothing.
  Future<void> replaceMedicalInfo(
    int userId, {
    required List<MedicalCondition> conditions,
    required List<Allergy> allergies,
    required MedicalDetails details,
  }) async {
    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      await txn.delete(
        'MedicalConditions',
        where: 'UserId = ?',
        whereArgs: [userId],
      );

      for (final condition in conditions) {
        final data = condition.toMap()
          ..remove('Id')
          ..['UserId'] = userId;

        await txn.insert('MedicalConditions', data);
      }

      await txn.delete(
        'Allergies',
        where: 'UserId = ?',
        whereArgs: [userId],
      );

      for (final allergy in allergies) {
        final data = allergy.toMap()
          ..remove('Id')
          ..['UserId'] = userId;

        await txn.insert('Allergies', data);
      }

      await txn.insert(
        'MedicalDetails',
        details.toMap()..['UserId'] = userId,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }
}
