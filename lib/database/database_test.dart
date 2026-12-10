import 'package:flutter/material.dart';
import 'database_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = await DatabaseHelper.instance.database;

  final tables = await db.rawQuery('''
    SELECT name FROM sqlite_master
    WHERE type = 'table'
    AND name NOT LIKE 'sqlite_%'
    ORDER BY name
  ''');

  debugPrint('DATABASE CREATED SUCCESSFULLY');
  debugPrint('Database path: ${db.path}');
  debugPrint('Total tables: ${tables.length}');

  for (final table in tables) {
    debugPrint('Table: ${table['name']}');
  }

  final categories = await db.query('Categories');
  debugPrint('Categories: $categories');

  final foreignKeys = await db.rawQuery('PRAGMA foreign_keys');
  debugPrint('Foreign keys: $foreignKeys');

  runApp(
    const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('Database created successfully!'),
        ),
      ),
    ),
  );
}