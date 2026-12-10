
import '../database/database_helper.dart';
import '../models/user.dart';

class UserRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;


  Future<int> createUser(User user) async {
    final db = await _dbHelper.database;

    return await db.transaction((txn) async {
      final existingUsers = await txn.query(
        'Users',
        limit: 1,
      );

      if (existingUsers.isNotEmpty) {
        throw StateError('A user already exists on this device.');
      }

      final values = user.toMap();
      values.remove('Id');
      values.remove('CreatedAt');

      final userId = await txn.insert('Users', values);

      await txn.insert('UserSettings', {
        'UserId': userId,
      });

      return userId;
    });
  }

  
  Future<User?> getUserById(int id) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'Users',
      where: 'Id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return User.fromMap(result.first);
  }

  
  Future<User?> getUserByPhone(String phoneNumber) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'Users',
      where: 'PhoneNumber = ?',
      whereArgs: [phoneNumber],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return User.fromMap(result.first);
  }

  
  Future<User?> getLocalUser() async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'Users',
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return User.fromMap(result.first);
  }

  
  Future<bool> userExists(String phoneNumber) async {
    final user = await getUserByPhone(phoneNumber);

    return user != null;
  }

  
  Future<int> updateUser(User user) async {
    if (user.id == null) {
      throw ArgumentError('User ID is required.');
    }

    final db = await _dbHelper.database;

    return await db.update(
      'Users',
      {
        'FullName': user.fullName,
        'Gender': user.gender,
        'BirthDate': user.birthDate,
        'Address': user.address,
      },
      where: 'Id = ?',
      whereArgs: [user.id],
    );
  }

 
  Future<int> deleteUser(int id) async {
    final db = await _dbHelper.database;

    return await db.delete(
      'Users',
      where: 'Id = ?',
      whereArgs: [id],
    );
  }
}
