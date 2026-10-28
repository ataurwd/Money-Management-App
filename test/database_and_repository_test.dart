import 'package:flutter_test/flutter_test.dart';
import 'package:hisab/core/models/money.dart';
import 'package:hisab/data/database/app_database.dart';
import 'package:hisab/data/models/category_model.dart';
import 'package:hisab/data/models/debt_model.dart';
import 'package:hisab/data/models/enums.dart';
import 'package:hisab/data/models/person_model.dart';
import 'package:hisab/data/repositories/category_repository.dart';
import 'package:hisab/data/repositories/debt_repository.dart';
import 'package:hisab/data/repositories/person_repository.dart';
import 'package:hisab/data/repositories/transaction_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  late AppDatabase database;
  late CategoryRepository categoryRepo;
  late PersonRepository personRepo;
  late DebtRepository debtRepo;
  late TransactionRepository transactionRepo;

  setUp(() async {
    database = AppDatabase();
    await database.init(
      customFactory: databaseFactoryFfi,
      customPath: inMemoryDatabasePath,
    );

    categoryRepo = CategoryRepository(database);
    personRepo = PersonRepository(database);
    debtRepo = DebtRepository(database);
    transactionRepo = TransactionRepository(database, debtRepo);
  });

  tearDown(() async {
    await database.close();
  });

  group('Database & Seed Data Tests', () {
    test('Default categories are properly seeded on init', () async {
      final expenseCats = await categoryRepo.getCategories(type: 'expense');
      final incomeCats = await categoryRepo.getCategories(type: 'income');

      expect(expenseCats.length, 12);
      expect(incomeCats.length, 6);
      expect(expenseCats.any((c) => c.name == 'Food'), true);
      expect(incomeCats.any((c) => c.name == 'Salary'), true);
    });

    test('Add, update, and delete custom categories safely', () async {
      final customCat = CategoryModel(
        id: const Uuid().v4(),
        name: 'Photography',
        type: 'expense',
        iconName: 'camera',
        colorHex: '#3B82F6',
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );

      await categoryRepo.insertCategory(customCat);
      final fetched = await categoryRepo.getCategoryById(customCat.id);
      expect(fetched?.name, 'Photography');

      await categoryRepo.deleteCategory(customCat.id);
      final afterDelete = await categoryRepo.getCategoryById(customCat.id);
      expect(afterDelete, null);
    });
  });

  group('Lending & Repayment Ledger Tests (Rahim Scenario)', () {
    test('Lends ৳5,000 to Rahim, repays ৳2,000, outstanding becomes ৳3,000', () async {
      final now = DateTime.now();
      final nowMs = now.millisecondsSinceEpoch;

      final rahim = PersonModel(
        id: const Uuid().v4(),
        name: 'Rahim',
        phoneNumber: '01711111111',
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      await personRepo.insertPerson(rahim);

      // 1. User lends ৳5,000 to Rahim
      final lendDebtId = const Uuid().v4();
      final debt = DebtModel(
        id: lendDebtId,
        personId: rahim.id,
        personName: rahim.name,
        type: DebtType.lend,
        amount: Money.fromTaka(5000),
        repaidAmount: Money.zero,
        date: now,
        createdAt: nowMs,
        updatedAt: nowMs,
      );

      await debtRepo.insertDebt(debt, createInitialTransaction: true);

      // Verify outstanding and total receivables
      var fetchedDebt = await debtRepo.getDebtById(lendDebtId);
      expect(fetchedDebt?.outstandingAmount, Money.fromTaka(5000));
      expect(await debtRepo.getTotalReceivables(), Money.fromTaka(5000));

      // 2. Rahim repays ৳2,000
      await debtRepo.recordRepayment(
        debtId: lendDebtId,
        amount: Money.fromTaka(2000),
        date: now,
        note: 'Partial repayment',
      );

      // Verify new outstanding and receivables
      fetchedDebt = await debtRepo.getDebtById(lendDebtId);
      expect(fetchedDebt?.repaidAmount, Money.fromTaka(2000));
      expect(fetchedDebt?.outstandingAmount, Money.fromTaka(3000));
      expect(fetchedDebt?.isSettled, false);
      expect(await debtRepo.getTotalReceivables(), Money.fromTaka(3000));

      // 3. Rahim repays remaining ৳3,000
      await debtRepo.recordRepayment(
        debtId: lendDebtId,
        amount: Money.fromTaka(3000),
        date: now,
        note: 'Full settlement',
      );

      fetchedDebt = await debtRepo.getDebtById(lendDebtId);
      expect(fetchedDebt?.repaidAmount, Money.fromTaka(5000));
      expect(fetchedDebt?.outstandingAmount, Money.zero);
      expect(fetchedDebt?.isSettled, true);
      expect(await debtRepo.getTotalReceivables(), Money.zero);
    });

    test('Overpayment throws ArgumentError and preserves balance', () async {
      final now = DateTime.now();
      final nowMs = now.millisecondsSinceEpoch;

      final rahim = PersonModel(
        id: const Uuid().v4(),
        name: 'Rahim',
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      await personRepo.insertPerson(rahim);

      final lendDebtId = const Uuid().v4();
      final debt = DebtModel(
        id: lendDebtId,
        personId: rahim.id,
        type: DebtType.lend,
        amount: Money.fromTaka(5000),
        repaidAmount: Money.zero,
        date: now,
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      await debtRepo.insertDebt(debt, createInitialTransaction: true);

      // Try to repay ৳6,000 on a ৳5,000 debt
      expect(
        () async => await debtRepo.recordRepayment(
          debtId: lendDebtId,
          amount: Money.fromTaka(6000),
          date: now,
        ),
        throwsA(isA<ArgumentError>()),
      );

      // Verify balance was not corrupted
      final fetched = await debtRepo.getDebtById(lendDebtId);
      expect(fetched?.outstandingAmount, Money.fromTaka(5000));
      expect(fetched?.repaidAmount, Money.zero);
    });
  });

  group('Borrowing & Repayment Ledger Tests (Karim Scenario)', () {
    test('Borrows ৳10,000 from Karim, repays ৳4,000, outstanding becomes ৳6,000', () async {
      final now = DateTime.now();
      final nowMs = now.millisecondsSinceEpoch;

      final karim = PersonModel(
        id: const Uuid().v4(),
        name: 'Karim',
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      await personRepo.insertPerson(karim);

      final borrowDebtId = const Uuid().v4();
      final debt = DebtModel(
        id: borrowDebtId,
        personId: karim.id,
        type: DebtType.borrow,
        amount: Money.fromTaka(10000),
        repaidAmount: Money.zero,
        date: now,
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      await debtRepo.insertDebt(debt, createInitialTransaction: true);

      expect(await debtRepo.getTotalPayables(), Money.fromTaka(10000));

      // User repays ৳4,000 to Karim
      await debtRepo.recordRepayment(
        debtId: borrowDebtId,
        amount: Money.fromTaka(4000),
        date: now,
      );

      final fetched = await debtRepo.getDebtById(borrowDebtId);
      expect(fetched?.repaidAmount, Money.fromTaka(4000));
      expect(fetched?.outstandingAmount, Money.fromTaka(6000));
      expect(await debtRepo.getTotalPayables(), Money.fromTaka(6000));
    });
  });

  group('Dual Direction Lending and Borrowing (Never Auto-Netted)', () {
    test('Person with both lending and borrowing maintains distinct receivables and payables', () async {
      final now = DateTime.now();
      final nowMs = now.millisecondsSinceEpoch;

      final person = PersonModel(
        id: const Uuid().v4(),
        name: 'Jamal',
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      await personRepo.insertPerson(person);

      // User lends ৳5,000 to Jamal
      await debtRepo.insertDebt(
        DebtModel(
          id: const Uuid().v4(),
          personId: person.id,
          type: DebtType.lend,
          amount: Money.fromTaka(5000),
          repaidAmount: Money.zero,
          date: now,
          createdAt: nowMs,
          updatedAt: nowMs,
        ),
      );

      // User also borrows ৳2,000 from Jamal
      await debtRepo.insertDebt(
        DebtModel(
          id: const Uuid().v4(),
          personId: person.id,
          type: DebtType.borrow,
          amount: Money.fromTaka(2000),
          repaidAmount: Money.zero,
          date: now,
          createdAt: nowMs,
          updatedAt: nowMs,
        ),
      );

      final summary = await personRepo.getPersonFinancialSummary(person.id);

      // MUST NOT be netted to ৳3,000! They must remain separate:
      expect(summary.currentReceivable, Money.fromTaka(5000));
      expect(summary.currentPayable, Money.fromTaka(2000));
    });
  });

  group('Repayment Deletion & Recalculation Tests', () {
    test('Deleting a repayment recalculates the debt outstanding balance correctly', () async {
      final now = DateTime.now();
      final nowMs = now.millisecondsSinceEpoch;

      final person = PersonModel(
        id: const Uuid().v4(),
        name: 'Hasan',
        createdAt: nowMs,
        updatedAt: nowMs,
      );
      await personRepo.insertPerson(person);

      final debtId = const Uuid().v4();
      await debtRepo.insertDebt(
        DebtModel(
          id: debtId,
          personId: person.id,
          type: DebtType.lend,
          amount: Money.fromTaka(10000),
          repaidAmount: Money.zero,
          date: now,
          createdAt: nowMs,
          updatedAt: nowMs,
        ),
      );

      // Record ৳3,000 repayment
      await debtRepo.recordRepayment(
        debtId: debtId,
        amount: Money.fromTaka(3000),
        date: now,
      );

      var debt = await debtRepo.getDebtById(debtId);
      expect(debt?.outstandingAmount, Money.fromTaka(7000));

      // Find the repayment transaction
      final transactions = await transactionRepo.getTransactions();
      final repaymentTrans = transactions.firstWhere(
        (t) => t.type == TransactionType.lendingRepayment,
      );

      // Delete the repayment transaction
      await transactionRepo.deleteTransaction(repaymentTrans.id);

      // Verify the debt reverted back to ৳10,000 outstanding!
      debt = await debtRepo.getDebtById(debtId);
      expect(debt?.outstandingAmount, Money.fromTaka(10000));
      expect(debt?.repaidAmount, Money.zero);
    });
  });
}
