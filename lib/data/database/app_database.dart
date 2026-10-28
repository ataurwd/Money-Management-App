import 'package:flutter/foundation.dart';
import 'package:sqflite_common/sqlite_api.dart';
import 'database_factory.dart';
import 'tables.dart';

class AppDatabase {
  static const String databaseName = 'hisab_app.db';
  static const int databaseVersion = 1;

  Database? _db;

  Database get database {
    if (_db == null) {
      throw StateError('Database has not been initialized. Call init() first.');
    }
    return _db!;
  }

  bool get isOpen => _db != null && _db!.isOpen;

  Future<Database> init({DatabaseFactory? customFactory, String? customPath}) async {
    if (_db != null && _db!.isOpen) return _db!;

    final factory = customFactory ?? getAppDatabaseFactory();
    final path = customPath ?? (kIsWeb ? databaseName : databaseName);

    _db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onCreate: (db, version) async {
          await _createDb(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          // Future migration steps can be added here
        },
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );

    return _db!;
  }

  Future<void> _createDb(Database db) async {
    await db.execute(Tables.createCategoriesTable);
    await db.execute(Tables.createPeopleTable);
    await db.execute(Tables.createDebtsTable);
    await db.execute(Tables.createTransactionsTable);

    for (final indexQuery in Tables.createIndices) {
      await db.execute(indexQuery);
    }

    await _seedDefaultCategories(db);
  }

  Future<void> _seedDefaultCategories(DatabaseExecutor db) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    final defaultCategories = [
      // Expense categories
      {'id': 'cat_food', 'name': 'Food', 'type': 'expense', 'icon_name': 'restaurant', 'color_hex': '#F97316', 'is_default': 1, 'created_at': now},
      {'id': 'cat_transport', 'name': 'Transport', 'type': 'expense', 'icon_name': 'directions_car', 'color_hex': '#3B82F6', 'is_default': 1, 'created_at': now},
      {'id': 'cat_shopping', 'name': 'Shopping', 'type': 'expense', 'icon_name': 'shopping_bag', 'color_hex': '#A855F7', 'is_default': 1, 'created_at': now},
      {'id': 'cat_bills', 'name': 'Bills', 'type': 'expense', 'icon_name': 'receipt_long', 'color_hex': '#EAB308', 'is_default': 1, 'created_at': now},
      {'id': 'cat_rent', 'name': 'Rent', 'type': 'expense', 'icon_name': 'home', 'color_hex': '#854D0E', 'is_default': 1, 'created_at': now},
      {'id': 'cat_health', 'name': 'Health', 'type': 'expense', 'icon_name': 'medical_services', 'color_hex': '#EF4444', 'is_default': 1, 'created_at': now},
      {'id': 'cat_education', 'name': 'Education', 'type': 'expense', 'icon_name': 'school', 'color_hex': '#6366F1', 'is_default': 1, 'created_at': now},
      {'id': 'cat_entertainment', 'name': 'Entertainment', 'type': 'expense', 'icon_name': 'movie', 'color_hex': '#EC4899', 'is_default': 1, 'created_at': now},
      {'id': 'cat_travel', 'name': 'Travel', 'type': 'expense', 'icon_name': 'flight', 'color_hex': '#14B8A6', 'is_default': 1, 'created_at': now},
      {'id': 'cat_family', 'name': 'Family', 'type': 'expense', 'icon_name': 'people', 'color_hex': '#06B6D4', 'is_default': 1, 'created_at': now},
      {'id': 'cat_personal', 'name': 'Personal', 'type': 'expense', 'icon_name': 'face', 'color_hex': '#0EA5E9', 'is_default': 1, 'created_at': now},
      {'id': 'cat_other_exp', 'name': 'Other', 'type': 'expense', 'icon_name': 'more_horiz', 'color_hex': '#64748B', 'is_default': 1, 'created_at': now},

      // Income categories
      {'id': 'cat_salary', 'name': 'Salary', 'type': 'income', 'icon_name': 'payments', 'color_hex': '#10B981', 'is_default': 1, 'created_at': now},
      {'id': 'cat_freelancing', 'name': 'Freelancing', 'type': 'income', 'icon_name': 'laptop_mac', 'color_hex': '#3B82F6', 'is_default': 1, 'created_at': now},
      {'id': 'cat_business', 'name': 'Business', 'type': 'income', 'icon_name': 'store', 'color_hex': '#8B5CF6', 'is_default': 1, 'created_at': now},
      {'id': 'cat_investment', 'name': 'Investment', 'type': 'income', 'icon_name': 'trending_up', 'color_hex': '#14B8A6', 'is_default': 1, 'created_at': now},
      {'id': 'cat_gift', 'name': 'Gift', 'type': 'income', 'icon_name': 'card_giftcard', 'color_hex': '#EC4899', 'is_default': 1, 'created_at': now},
      {'id': 'cat_other_inc', 'name': 'Other', 'type': 'income', 'icon_name': 'more_horiz', 'color_hex': '#64748B', 'is_default': 1, 'created_at': now},
    ];

    final batch = db.batch();
    for (final cat in defaultCategories) {
      batch.insert(Tables.categories, cat);
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
      _db = null;
    }
  }

  Future<void> clearAllData() async {
    final db = database;
    await db.transaction((txn) async {
      await txn.delete(Tables.transactions);
      await txn.delete(Tables.debts);
      await txn.delete(Tables.people);
      await txn.delete(Tables.categories);
      await _seedDefaultCategories(txn);
    });
  }
}
