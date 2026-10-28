import 'dart:convert';
import 'package:csv/csv.dart';
import 'package:sqflite_common/sqlite_api.dart';
import '../../core/models/money.dart';
import '../../data/database/app_database.dart';
import '../../data/database/tables.dart';
import '../../data/models/enums.dart';
import '../../data/repositories/settings_repository.dart';

class BackupResult {
  final bool success;
  final String message;
  final int? importedTransactions;
  final int? importedPeople;
  final int? importedDebts;

  const BackupResult({
    required this.success,
    required this.message,
    this.importedTransactions,
    this.importedPeople,
    this.importedDebts,
  });
}

class BackupService {
  final AppDatabase _database;
  final SettingsRepository _settingsRepository;

  static const int currentSchemaVersion = 1;

  BackupService(this._database, this._settingsRepository);

  Database get _db => _database.database;

  /// Generates a complete JSON backup of all tables and settings
  Future<String> exportJsonBackup() async {
    final categories = await _db.query(Tables.categories);
    final people = await _db.query(Tables.people);
    final debts = await _db.query(Tables.debts);
    final transactions = await _db.query(Tables.transactions);
    final openingBalance = _settingsRepository.getOpeningBalance();

    final backupMap = {
      'appName': 'Hisab',
      'schemaVersion': currentSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'data': {
        'categories': categories,
        'people': people,
        'debts': debts,
        'transactions': transactions,
        'settings': {
          'openingBalance': openingBalance.paisa,
        },
      },
    };

    return const JsonEncoder.withIndent('  ').convert(backupMap);
  }

  /// Restores complete JSON backup atomically
  Future<BackupResult> restoreJsonBackup(String jsonString) async {
    try {
      final dynamic decoded = jsonDecode(jsonString);
      if (decoded is! Map<String, dynamic>) {
        return const BackupResult(
          success: false,
          message: 'Invalid backup file format: root must be a JSON object.',
        );
      }

      final schemaVersion = decoded['schemaVersion'];
      if (schemaVersion == null || schemaVersion is! int) {
        return const BackupResult(
          success: false,
          message: 'Missing or invalid schema version in backup file.',
        );
      }

      if (schemaVersion > currentSchemaVersion) {
        return BackupResult(
          success: false,
          message: 'Backup version $schemaVersion is newer than current app version ($currentSchemaVersion). Please update the app.',
        );
      }

      final data = decoded['data'];
      if (data == null || data is! Map<String, dynamic>) {
        return const BackupResult(
          success: false,
          message: 'Backup data payload is missing or invalid.',
        );
      }

      final categoriesList = (data['categories'] as List<dynamic>?) ?? [];
      final peopleList = (data['people'] as List<dynamic>?) ?? [];
      final debtsList = (data['debts'] as List<dynamic>?) ?? [];
      final transactionsList = (data['transactions'] as List<dynamic>?) ?? [];
      final settingsMap = data['settings'] as Map<String, dynamic>?;

      // Atomic restore
      await _db.transaction((txn) async {
        // Clear existing data
        await txn.delete(Tables.transactions);
        await txn.delete(Tables.debts);
        await txn.delete(Tables.people);
        await txn.delete(Tables.categories);

        // Insert categories
        final catBatch = txn.batch();
        for (final item in categoriesList) {
          if (item is Map<String, dynamic>) {
            catBatch.insert(Tables.categories, item);
          }
        }
        await catBatch.commit(noResult: true);

        // Insert people
        final peopleBatch = txn.batch();
        for (final item in peopleList) {
          if (item is Map<String, dynamic>) {
            peopleBatch.insert(Tables.people, item);
          }
        }
        await peopleBatch.commit(noResult: true);

        // Insert debts
        final debtsBatch = txn.batch();
        for (final item in debtsList) {
          if (item is Map<String, dynamic>) {
            debtsBatch.insert(Tables.debts, item);
          }
        }
        await debtsBatch.commit(noResult: true);

        // Insert transactions
        final transBatch = txn.batch();
        for (final item in transactionsList) {
          if (item is Map<String, dynamic>) {
            transBatch.insert(Tables.transactions, item);
          }
        }
        await transBatch.commit(noResult: true);
      });

      // Restore settings
      if (settingsMap != null && settingsMap['openingBalance'] is int) {
        final openingPaisa = settingsMap['openingBalance'] as int;
        await _settingsRepository.setOpeningBalance(Money.fromPaisa(openingPaisa));
      }

      return BackupResult(
        success: true,
        message: 'Data successfully restored!',
        importedTransactions: transactionsList.length,
        importedPeople: peopleList.length,
        importedDebts: debtsList.length,
      );
    } catch (e) {
      return BackupResult(
        success: false,
        message: 'Failed to restore backup: $e',
      );
    }
  }

  /// Exports all transactions into CSV format
  Future<String> exportTransactionsCsv() async {
    final query = '''
      SELECT 
        t.id,
        t.date,
        t.time,
        t.type,
        c.name as category_name,
        p.name as person_name,
        t.amount,
        t.note,
        t.debt_id
      FROM ${Tables.transactions} t
      LEFT JOIN ${Tables.categories} c ON t.category_id = c.id
      LEFT JOIN ${Tables.people} p ON t.person_id = p.id
      ORDER BY t.date DESC, t.created_at DESC
    ''';

    final rows = await _db.rawQuery(query);

    final csvData = <List<dynamic>>[
      [
        'Transaction ID',
        'Date',
        'Time',
        'Type',
        'Category',
        'Person',
        'Amount (BDT)',
        'Amount (Paisa)',
        'Note',
        'Linked Debt ID'
      ],
    ];

    for (final row in rows) {
      final amountPaisa = row['amount'] as int? ?? 0;
      final amountTaka = (amountPaisa / 100.0).toStringAsFixed(2);
      final typeStr = row['type'] as String;
      final type = TransactionType.fromString(typeStr);

      csvData.add([
        row['id'] ?? '',
        row['date'] ?? '',
        row['time'] ?? '',
        type.displayName,
        row['category_name'] ?? '',
        row['person_name'] ?? '',
        amountTaka,
        amountPaisa,
        row['note'] ?? '',
        row['debt_id'] ?? '',
      ]);
    }

    return csv.encode(csvData);
  }
}
