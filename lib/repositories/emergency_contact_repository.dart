import '../database/database_helper.dart';
import '../models/emergency_contact.dart';

class EmergencyContactRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // CREATE
  Future<int> createContact(EmergencyContact contact) async {
    final db = await _dbHelper.database;

    final data = contact.toMap()..remove('Id');

    return db.insert('EmergencyContacts', data);
  }

  // READ ALL (oldest first, so "Contact 1" stays first)
  Future<List<EmergencyContact>> getContacts(int userId) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'EmergencyContacts',
      where: 'UserId = ?',
      whereArgs: [userId],
      orderBy: 'Id ASC',
    );

    return result.map(EmergencyContact.fromMap).toList();
  }

  // READ BY ID
  Future<EmergencyContact?> getContactById(int contactId, int userId) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'EmergencyContacts',
      where: 'Id = ? AND UserId = ?',
      whereArgs: [contactId, userId],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return EmergencyContact.fromMap(result.first);
  }

  // UPDATE
  Future<int> updateContact(EmergencyContact contact) async {
    if (contact.id == null) {
      throw ArgumentError('Contact ID is required.');
    }

    final db = await _dbHelper.database;

    return db.update(
      'EmergencyContacts',
      {
        'FullName': contact.fullName,
        'Relationship': contact.relationship,
        'PhoneNumber': contact.phoneNumber,
      },
      where: 'Id = ? AND UserId = ?',
      whereArgs: [contact.id, contact.userId],
    );
  }

  // DELETE
  Future<int> deleteContact(int contactId, int userId) async {
    final db = await _dbHelper.database;

    return db.delete(
      'EmergencyContacts',
      where: 'Id = ? AND UserId = ?',
      whereArgs: [contactId, userId],
    );
  }

  // REPLACE ALL (used by the Edit My Information form)
  Future<void> replaceContacts(
    int userId,
    List<EmergencyContact> contacts,
  ) async {
    final db = await _dbHelper.database;

    await db.transaction((txn) async {
      await txn.delete(
        'EmergencyContacts',
        where: 'UserId = ?',
        whereArgs: [userId],
      );

      for (final contact in contacts) {
        final data = contact.toMap()
          ..remove('Id')
          ..['UserId'] = userId;

        await txn.insert('EmergencyContacts', data);
      }
    });
  }
}
