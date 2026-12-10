import '../database/database_helper.dart';
import '../models/category.dart';

class CategoryRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<Category>> getAllCategories() async {
    final db = await _dbHelper.database;

    final result = await db.query('Categories', orderBy: 'Id ASC');

    return result.map(Category.fromMap).toList();
  }

  Future<Category?> getCategoryById(int id) async {
    final db = await _dbHelper.database;

    final result = await db.query(
      'Categories',
      where: 'Id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) {
      return null;
    }

    return Category.fromMap(result.first);
  }
}
