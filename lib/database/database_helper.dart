import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import 'database_tables.dart';

class DatabaseHelper {
  // Singleton
  static final DatabaseHelper instance = DatabaseHelper._();

  DatabaseHelper._();

  Future<Database>? _databaseFuture;

  // Database connection
  Future<Database> get database {
    return _databaseFuture ??= _initDatabase();
  }

  // Initialize database
  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, 'mira.db');

    return await openDatabase(
      path,
      version: 1,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
    );
  }

  // Enable foreign keys
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  // Create tables
  Future<void> _onCreate(Database db, int version) async {
    await db.execute(DatabaseTables.createUsers);
    await db.execute(DatabaseTables.createCategories);
    await db.execute(DatabaseTables.createReminders);
    await db.execute(DatabaseTables.createReminderDays);
    await db.execute(DatabaseTables.createReminderCompletions);
    await db.execute(DatabaseTables.createEmergencyContacts);
    await db.execute(DatabaseTables.createMedicalConditions);
    await db.execute(DatabaseTables.createAllergies);
    await db.execute(DatabaseTables.createMedicalDetails);
    await db.execute(DatabaseTables.createMedications);
    await db.execute(DatabaseTables.createUserSettings);

    await _seedCategories(db);
  }

  // Insert default categories
  Future<void> _seedCategories(Database db) async {
    await db.insert('Categories', {
      'Id': 1,
      'Name': 'Medication & Health',
    });

    await db.insert('Categories', {
      'Id': 2,
      'Name': 'Daily Routines',
    });

    await db.insert('Categories', {
      'Id': 3,
      'Name': 'Activities & Communication',
    });
  }
}