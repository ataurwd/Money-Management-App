import 'package:flutter_test/flutter_test.dart';
import 'package:hisab/core/models/money.dart';
import 'package:hisab/data/database/app_database.dart';
import 'package:hisab/data/models/enums.dart';
import 'package:hisab/data/models/person_model.dart';
import 'package:hisab/data/models/transaction_model.dart';
import 'package:hisab/data/repositories/debt_repository.dart';
import 'package:hisab/data/repositories/person_repository.dart';
import 'package:hisab/data/repositories/settings_repository.dart';
import 'package:hisab/data/repositories/transaction_repository.dart';
import 'package:hisab/features/backup/backup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late AppDatabase database;
  late SettingsRepository settingsRepo;
  late BackupService backupService;
  late TransactionRepository transactionRepo;
  late PersonRepository personRepo;
  late DebtRepository debtRepo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'settings_opening_balance': 500000});
    final prefs = await SharedPreferences.getInstance();
    settingsRepo = SettingsRepository(prefs);

    database = AppDatabase();
    await database.init(
      customFactory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );

    debtRepo = DebtRepository(database);
    transactionRepo = TransactionRepository(database, debtRepo);
    personRepo = PersonRepository(database);
    backupService = BackupService(database, settingsRepo);
  });

  tearDown(() async {
    await database.close();
  });

  group('Backup and Restore Tests', () {
    test('JSON Export and Restore Roundtrip maintains data integrity', () async {
      final now = DateTime.now();
      final nowMs = now.millisecondsSinceEpoch;

      final person = PersonModel(
        id: const Uuid().v4(),
        name: 'Tanvir',
        phoneNumber: '01700000000',
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      await personRepo.insertPerson(person);

      final trans = TransactionModel(
        id: const Uuid().v4(),
        type: TransactionType.income,
        amount: Money.fromTaka(25000),
        date: now,
        note: 'Consulting payment',
        personId: person.id,
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      await transactionRepo.insertTransaction(trans);

      // 1. Export JSON backup
      final jsonBackup = await backupService.exportJsonBackup();
      expect(jsonBackup.contains('Tanvir'), true);
      expect(jsonBackup.contains('Consulting payment'), true);

      // 2. Clear Database
      await database.clearAllData();
      expect(await transactionRepo.getTransactions(), isEmpty);
      expect(await personRepo.getAllPeople(), isEmpty);

      // 3. Restore from JSON backup
      final result = await backupService.restoreJsonBackup(jsonBackup);
      expect(result.success, true);
      expect(result.importedTransactions, 1);
      expect(result.importedPeople, 1);

      // 4. Verify data restored faithfully
      final restoredPeople = await personRepo.getAllPeople();
      expect(restoredPeople.first.name, 'Tanvir');

      final restoredTrans = await transactionRepo.getTransactions();
      expect(restoredTrans.first.amount, Money.fromTaka(25000));
      expect(restoredTrans.first.note, 'Consulting payment');

      // Verify opening balance was restored
      expect(settingsRepo.getOpeningBalance(), Money.fromTaka(5000));
    });

    test('Corrupted or invalid JSON backup is rejected safely', () async {
      final result = await backupService.restoreJsonBackup('{ invalid json');
      expect(result.success, false);
      expect(result.message.contains('Failed to restore'), true);

      final invalidVersion = await backupService.restoreJsonBackup(
        '{"schemaVersion": 999, "data": {}}',
      );
      expect(invalidVersion.success, false);
      expect(invalidVersion.message.contains('newer than current app version'), true);
    });

    test('CSV Export contains header and formatted transactions', () async {
      final now = DateTime.now();
      await transactionRepo.insertTransaction(
        TransactionModel(
          id: const Uuid().v4(),
          type: TransactionType.expense,
          amount: Money.fromTaka(750),
          date: now,
          note: 'Office coffee and snacks',
          createdAt: now.millisecondsSinceEpoch,
          updatedAt: now.millisecondsSinceEpoch,
        ),
      );

      final csv = await backupService.exportTransactionsCsv();
      expect(csv.contains('Transaction ID,Date,Time,Type,Category,Person,Amount (BDT)'), true);
      expect(csv.contains('Office coffee and snacks'), true);
      expect(csv.contains('750.00'), true);
    });
  });
}
