import 'package:uuid/uuid.dart';
import '../../core/models/money.dart';
import '../database/app_database.dart';
import '../models/category_model.dart';
import '../models/debt_model.dart';
import '../models/enums.dart';
import '../models/person_model.dart';
import '../models/transaction_model.dart';
import '../repositories/category_repository.dart';
import '../repositories/debt_repository.dart';
import '../repositories/person_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/transaction_repository.dart';

class DemoDataService {
  final AppDatabase _database;
  final TransactionRepository _transactionRepository;
  final DebtRepository _debtRepository;
  final PersonRepository _personRepository;
  final CategoryRepository _categoryRepository;
  final SettingsRepository _settingsRepository;

  static const _uuid = Uuid();

  DemoDataService(
    this._database,
    this._transactionRepository,
    this._debtRepository,
    this._personRepository,
    this._categoryRepository,
    this._settingsRepository,
  );

  Future<void> loadSampleData() async {
    // Clear existing data cleanly
    await _database.clearAllData();

    // Set opening balance to ৳10,000
    await _settingsRepository.setOpeningBalance(Money.fromTaka(10000));

    final categories = await _categoryRepository.getCategories();
    final foodCat = categories.firstWhere((c) => c.name == 'Food');
    final salaryCat = categories.firstWhere((c) => c.name == 'Salary');
    final freelancingCat = categories.firstWhere((c) => c.name == 'Freelancing');
    final billsCat = categories.firstWhere((c) => c.name == 'Bills');
    final transportCat = categories.firstWhere((c) => c.name == 'Transport');
    final shoppingCat = categories.firstWhere((c) => c.name == 'Shopping');

    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;

    // 1. Create Contacts: Rahim and Karim
    final rahim = PersonModel(
      id: _uuid.v4(),
      name: 'Rahim Ahmed',
      phoneNumber: '01712345678',
      note: 'Colleague at TechCorp',
      createdAt: nowMs - 86400000 * 15,
      updatedAt: nowMs - 86400000 * 15,
    );
    final karim = PersonModel(
      id: _uuid.v4(),
      name: 'Karim Ullah',
      phoneNumber: '01898765432',
      note: 'Childhood friend',
      createdAt: nowMs - 86400000 * 20,
      updatedAt: nowMs - 86400000 * 20,
    );

    await _personRepository.insertPerson(rahim);
    await _personRepository.insertPerson(karim);

    // 2. Lend ৳5,000 to Rahim (Prompt example)
    final rahimLendId = _uuid.v4();
    final lendDate = now.subtract(const Duration(days: 10));
    final rahimDebt = DebtModel(
      id: rahimLendId,
      personId: rahim.id,
      personName: rahim.name,
      type: DebtType.lend,
      amount: Money.fromTaka(5000),
      repaidAmount: Money.zero,
      date: lendDate,
      dueDate: now.add(const Duration(days: 20)),
      note: 'Emergency personal loan',
      createdAt: lendDate.millisecondsSinceEpoch,
      updatedAt: lendDate.millisecondsSinceEpoch,
    );
    await _debtRepository.insertDebt(rahimDebt, createInitialTransaction: true);

    // Rahim repays ৳2,000 (Prompt example: outstanding becomes ৳3,000)
    final rahimRepaymentDate = now.subtract(const Duration(days: 3));
    await _debtRepository.recordRepayment(
      debtId: rahimLendId,
      amount: Money.fromTaka(2000),
      date: rahimRepaymentDate,
      time: '14:30',
      note: 'Rahim repaid ৳2,000 via bKash',
    );

    // 3. Borrow ৳10,000 from Karim (Prompt example)
    final karimBorrowId = _uuid.v4();
    final borrowDate = now.subtract(const Duration(days: 14));
    final karimDebt = DebtModel(
      id: karimBorrowId,
      personId: karim.id,
      personName: karim.name,
      type: DebtType.borrow,
      amount: Money.fromTaka(10000),
      repaidAmount: Money.zero,
      date: borrowDate,
      dueDate: now.add(const Duration(days: 16)),
      note: 'Borrowed for laptop repairs',
      createdAt: borrowDate.millisecondsSinceEpoch,
      updatedAt: borrowDate.millisecondsSinceEpoch,
    );
    await _debtRepository.insertDebt(karimDebt, createInitialTransaction: true);

    // User repays ৳4,000 to Karim (Prompt example: outstanding becomes ৳6,000)
    final karimRepaymentDate = now.subtract(const Duration(days: 5));
    await _debtRepository.recordRepayment(
      debtId: karimBorrowId,
      amount: Money.fromTaka(4000),
      date: karimRepaymentDate,
      time: '18:15',
      note: 'Partial repayment to Karim',
    );

    // 4. Incomes
    await _transactionRepository.insertTransaction(
      TransactionModel(
        id: _uuid.v4(),
        type: TransactionType.income,
        amount: Money.fromTaka(45000),
        date: now.subtract(const Duration(days: 12)),
        time: '10:00',
        categoryId: salaryCat.id,
        categoryName: salaryCat.name,
        categoryIcon: salaryCat.iconName,
        categoryColor: salaryCat.colorHex,
        note: 'Monthly salary from employer',
        createdAt: now.subtract(const Duration(days: 12)).millisecondsSinceEpoch,
        updatedAt: now.subtract(const Duration(days: 12)).millisecondsSinceEpoch,
      ),
    );

    await _transactionRepository.insertTransaction(
      TransactionModel(
        id: _uuid.v4(),
        type: TransactionType.income,
        amount: Money.fromTaka(15000),
        date: now.subtract(const Duration(days: 6)),
        time: '16:45',
        categoryId: freelancingCat.id,
        categoryName: freelancingCat.name,
        categoryIcon: freelancingCat.iconName,
        categoryColor: freelancingCat.colorHex,
        note: 'Website development milestone payment',
        createdAt: now.subtract(const Duration(days: 6)).millisecondsSinceEpoch,
        updatedAt: now.subtract(const Duration(days: 6)).millisecondsSinceEpoch,
      ),
    );

    // 5. Expenses
    final expenses = [
      {
        'cat': foodCat,
        'amount': 4200.0,
        'daysAgo': 8,
        'time': '19:20',
        'note': 'Weekly grocery bazaar & fruits'
      },
      {
        'cat': billsCat,
        'amount': 2850.0,
        'daysAgo': 7,
        'time': '11:15',
        'note': 'DESCO Electricity & Internet Bill'
      },
      {
        'cat': transportCat,
        'amount': 650.0,
        'daysAgo': 4,
        'time': '09:00',
        'note': 'Uber ride to Client meeting'
      },
      {
        'cat': foodCat,
        'amount': 1450.0,
        'daysAgo': 2,
        'time': '20:30',
        'note': 'Dinner at Sultan\'s Dine'
      },
      {
        'cat': shoppingCat,
        'amount': 3400.0,
        'daysAgo': 1,
        'time': '17:00',
        'note': 'New formal shirt and accessories'
      },
      {
        'cat': transportCat,
        'amount': 300.0,
        'daysAgo': 0,
        'time': '08:30',
        'note': 'Metro rail & rickshaw fare'
      },
    ];

    for (final exp in expenses) {
      final cat = exp['cat'] as CategoryModel;
      final amount = exp['amount'] as double;
      final daysAgo = exp['daysAgo'] as int;
      final time = exp['time'] as String;
      final note = exp['note'] as String;
      final date = now.subtract(Duration(days: daysAgo));

      await _transactionRepository.insertTransaction(
        TransactionModel(
          id: _uuid.v4(),
          type: TransactionType.expense,
          amount: Money.fromTaka(amount),
          date: date,
          time: time,
          categoryId: cat.id,
          categoryName: cat.name,
          categoryIcon: cat.iconName,
          categoryColor: cat.colorHex,
          note: note,
          createdAt: date.millisecondsSinceEpoch,
          updatedAt: date.millisecondsSinceEpoch,
        ),
      );
    }
  }
}
