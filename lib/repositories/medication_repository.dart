import '../database/database_helper.dart';
import '../models/medication.dart';

class MedicationRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // READ ALL (oldest first, so the order the user chose is kept)
  Future<List<Medication>> getMedications(int userId) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'Medications',
      where: 'UserId = ?',
      whereArgs: [userId],
      orderBy: 'Id ASC',
    );

    return result.map(Medication.fromMap).toList();
  }

  // UPDATE (refresh name, dose and schedule from the linked reminder)
  Future<int> updateMedication(Medication medication) async {
    if (medication.id == null) {
      throw ArgumentError('Medication ID is required.');
    }

    final db = await _dbHelper.database;

    return db.update(
      'Medications',
      {
        'MedicationName': medication.medicationName,
        'Dosage': medication.dosage,
        'Schedule': medication.schedule.toJson(),
        'Notes': medication.notes,
      },
      where: 'Id = ? AND UserId = ?',
      whereArgs: [medication.id, medication.userId],
    );
  }

  // DELETE
  Future<int> deleteMedication(int medicationId, int userId) async {
    final db = await _dbHelper.database;

    return db.delete(
      'Medications',
      where: 'Id = ? AND UserId = ?',
      whereArgs: [medicationId, userId],
    );
  }

  // REPLACE ALL (used by the Edit My Information form)
  Future<void> replaceMedications(
    int userId,
    List<Medication> medications,
  ) async {
    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      await txn.delete('Medications', where: 'UserId = ?', whereArgs: [userId]);

      for (final medication in medications) {
        final data = medication.toMap()
          ..remove('Id')
          ..['UserId'] = userId;

        await txn.insert('Medications', data);
      }
    });
  }
}
