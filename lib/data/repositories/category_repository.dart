import 'package:sqflite_common/sqlite_api.dart';
import '../database/app_database.dart';
import '../database/tables.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final AppDatabase _database;

  CategoryRepository(this._database);

  Database get _db => _database.database;

  Future<List<CategoryModel>> getCategories({String? type}) async {
    final List<Map<String, dynamic>> maps;
    if (type != null) {
      maps = await _db.query(
        Tables.categories,
        where: 'type = ?',
        whereArgs: [type],
        orderBy: 'is_default DESC, name ASC',
      );
    } else {
      maps = await _db.query(
        Tables.categories,
        orderBy: 'type ASC, is_default DESC, name ASC',
      );
    }
    return maps.map((m) => CategoryModel.fromMap(m)).toList();
  }

  Future<CategoryModel?> getCategoryById(String id) async {
    final maps = await _db.query(
      Tables.categories,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return CategoryModel.fromMap(maps.first);
  }

  Future<void> insertCategory(CategoryModel category) async {
    await _db.insert(
      Tables.categories,
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateCategory(CategoryModel category) async {
    await _db.update(
      Tables.categories,
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<int> getTransactionCountForCategory(String categoryId) async {
    final result = await _db.rawQuery(
      'SELECT COUNT(*) as count FROM ${Tables.transactions} WHERE category_id = ?',
      [categoryId],
    );
    return result.isNotEmpty && result.first.values.isNotEmpty
        ? (result.first.values.first as int? ?? 0)
        : 0;
  }

  Future<void> deleteCategory(String id) async {
    await _db.transaction((txn) async {
      // Reassign transactions using this category to null to preserve historical transactions
      await txn.update(
        Tables.transactions,
        {'category_id': null},
        where: 'category_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        Tables.categories,
        where: 'id = ? AND is_default = 0',
        whereArgs: [id],
      );
    });
  }
}
