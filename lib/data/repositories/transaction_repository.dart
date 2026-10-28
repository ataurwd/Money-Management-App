import 'package:intl/intl.dart';
import 'package:sqflite_common/sqlite_api.dart';
import '../../core/models/money.dart';
import '../database/app_database.dart';
import '../database/tables.dart';
import '../models/enums.dart';
import '../models/summary_model.dart';
import '../models/transaction_filter.dart';
import '../models/transaction_model.dart';
import 'debt_repository.dart';

class TransactionRepository {
  final AppDatabase _database;
  final DebtRepository _debtRepository;

  TransactionRepository(this._database, this._debtRepository);

  Database get _db => _database.database;

  static String formatDate(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  Future<List<TransactionModel>> getTransactions({
    TransactionFilter? filter,
    int? limit,
    int? offset,
  }) async {
    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (filter != null) {
      if (filter.types != null && filter.types!.isNotEmpty) {
        final placeholders = List.filled(filter.types!.length, '?').join(',');
        whereClauses.add('t.type IN ($placeholders)');
        whereArgs.addAll(filter.types!.map((type) => type.name));
      }

      if (filter.startDate != null) {
        whereClauses.add('t.date >= ?');
        whereArgs.add(formatDate(filter.startDate!));
      }

      if (filter.endDate != null) {
        whereClauses.add('t.date <= ?');
        whereArgs.add(formatDate(filter.endDate!));
      }

      if (filter.categoryId != null) {
        whereClauses.add('t.category_id = ?');
        whereArgs.add(filter.categoryId);
      }

      if (filter.personId != null) {
        whereClauses.add('t.person_id = ?');
        whereArgs.add(filter.personId);
      }

      if (filter.minAmount != null) {
        whereClauses.add('t.amount >= ?');
        whereArgs.add(filter.minAmount!.paisa);
      }

      if (filter.maxAmount != null) {
        whereClauses.add('t.amount <= ?');
        whereArgs.add(filter.maxAmount!.paisa);
      }

      if (filter.searchQuery != null && filter.searchQuery!.trim().isNotEmpty) {
        final query = '%${filter.searchQuery!.trim()}%';
        whereClauses.add('''
          (t.note LIKE ? OR c.name LIKE ? OR p.name LIKE ?)
        ''');
        whereArgs.addAll([query, query, query]);
      }
    }

    final whereString = whereClauses.isNotEmpty ? 'WHERE ${whereClauses.join(' AND ')}' : '';
    final limitString = limit != null ? 'LIMIT $limit' : '';
    final offsetString = offset != null ? 'OFFSET $offset' : '';

    final query = '''
      SELECT 
        t.*,
        c.name as category_name,
        c.icon_name as category_icon,
        c.color_hex as category_color,
        p.name as person_name
      FROM ${Tables.transactions} t
      LEFT JOIN ${Tables.categories} c ON t.category_id = c.id
      LEFT JOIN ${Tables.people} p ON t.person_id = p.id
      $whereString
      ORDER BY t.date DESC, t.created_at DESC
      $limitString $offsetString
    ''';

    final results = await _db.rawQuery(query, whereArgs);
    return results.map((m) => TransactionModel.fromMap(m)).toList();
  }

  Future<TransactionModel?> getTransactionById(String id) async {
    final query = '''
      SELECT 
        t.*,
        c.name as category_name,
        c.icon_name as category_icon,
        c.color_hex as category_color,
        p.name as person_name
      FROM ${Tables.transactions} t
      LEFT JOIN ${Tables.categories} c ON t.category_id = c.id
      LEFT JOIN ${Tables.people} p ON t.person_id = p.id
      WHERE t.id = ?
      LIMIT 1
    ''';

    final results = await _db.rawQuery(query, [id]);
    if (results.isEmpty) return null;
    return TransactionModel.fromMap(results.first);
  }

  Future<void> insertTransaction(TransactionModel transaction) async {
    final map = transaction.toMap();
    map['date'] = formatDate(transaction.date);

    await _db.insert(
      Tables.transactions,
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    await _db.transaction((txn) async {
      final map = transaction.toMap();
      map['date'] = formatDate(transaction.date);

      await txn.update(
        Tables.transactions,
        map,
        where: 'id = ?',
        whereArgs: [transaction.id],
      );

      // If linked to a debt and is a repayment, recalculate debt balance
      if (transaction.debtId != null &&
          (transaction.type == TransactionType.lendingRepayment ||
              transaction.type == TransactionType.borrowingRepayment)) {
        await _debtRepository.recalculateDebtRepaidAmount(txn, transaction.debtId!);
      }
    });
  }

  Future<void> deleteTransaction(String id) async {
    await _db.transaction((txn) async {
      final existing = await txn.query(
        Tables.transactions,
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (existing.isEmpty) return;

      final debtId = existing.first['debt_id'] as String?;
      final typeStr = existing.first['type'] as String;

      await txn.delete(
        Tables.transactions,
        where: 'id = ?',
        whereArgs: [id],
      );

      // If this was a repayment, recalculate the debt
      if (debtId != null &&
          (typeStr == TransactionType.lendingRepayment.name ||
              typeStr == TransactionType.borrowingRepayment.name)) {
        await _debtRepository.recalculateDebtRepaidAmount(txn, debtId);
      }
    });
  }

  Future<DashboardSummary> getDashboardSummary({
    DateTime? startDate,
    DateTime? endDate,
    Money openingBalance = Money.zero,
  }) async {
    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (startDate != null) {
      whereClauses.add('date >= ?');
      whereArgs.add(formatDate(startDate));
    }
    if (endDate != null) {
      whereClauses.add('date <= ?');
      whereArgs.add(formatDate(endDate));
    }

    final whereString = whereClauses.isNotEmpty ? 'WHERE ${whereClauses.join(' AND ')}' : '';

    final query = '''
      SELECT 
        type,
        COALESCE(SUM(amount), 0) as total
      FROM ${Tables.transactions}
      $whereString
      GROUP BY type
    ''';

    final results = await _db.rawQuery(query, whereArgs);

    int totalIncomePaisa = 0;
    int totalExpensePaisa = 0;
    int totalLentPaisa = 0;
    int totalLendingRepaymentsPaisa = 0;
    int totalBorrowedPaisa = 0;
    int totalBorrowingRepaymentsPaisa = 0;

    for (final row in results) {
      final typeStr = row['type'] as String;
      final total = row['total'] as int? ?? 0;

      if (typeStr == TransactionType.income.name) {
        totalIncomePaisa += total;
      } else if (typeStr == TransactionType.expense.name) {
        totalExpensePaisa += total;
      } else if (typeStr == TransactionType.moneyLent.name) {
        totalLentPaisa += total;
      } else if (typeStr == TransactionType.lendingRepayment.name) {
        totalLendingRepaymentsPaisa += total;
      } else if (typeStr == TransactionType.moneyBorrowed.name) {
        totalBorrowedPaisa += total;
      } else if (typeStr == TransactionType.borrowingRepayment.name) {
        totalBorrowingRepaymentsPaisa += total;
      }
    }

    // Outstanding balances are global authoritative debt records
    final moneyToReceive = await _debtRepository.getTotalReceivables();
    final moneyToPay = await _debtRepository.getTotalPayables();

    return DashboardSummary(
      openingBalance: openingBalance,
      totalIncome: Money.fromPaisa(totalIncomePaisa),
      totalExpenses: Money.fromPaisa(totalExpensePaisa),
      moneyToReceive: moneyToReceive,
      moneyToPay: moneyToPay,
      totalLentOutflow: Money.fromPaisa(totalLentPaisa),
      totalLendingRepaymentsInflow: Money.fromPaisa(totalLendingRepaymentsPaisa),
      totalBorrowedInflow: Money.fromPaisa(totalBorrowedPaisa),
      totalBorrowingRepaymentsOutflow: Money.fromPaisa(totalBorrowingRepaymentsPaisa),
    );
  }

  Future<List<CategorySummary>> getCategorySummaries({
    required String type, // 'expense' or 'income'
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final whereClauses = <String>['t.type = ?'];
    final whereArgs = <dynamic>[type];

    if (startDate != null) {
      whereClauses.add('t.date >= ?');
      whereArgs.add(formatDate(startDate));
    }
    if (endDate != null) {
      whereClauses.add('t.date <= ?');
      whereArgs.add(formatDate(endDate));
    }

    final whereString = 'WHERE ${whereClauses.join(' AND ')}';

    final query = '''
      SELECT 
        COALESCE(c.id, 'uncategorized') as cat_id,
        COALESCE(c.name, 'Uncategorized') as cat_name,
        COALESCE(c.icon_name, 'more_horiz') as cat_icon,
        COALESCE(c.color_hex, '#64748B') as cat_color,
        COALESCE(SUM(t.amount), 0) as total_amount,
        COUNT(t.id) as trans_count
      FROM ${Tables.transactions} t
      LEFT JOIN ${Tables.categories} c ON t.category_id = c.id
      $whereString
      GROUP BY c.id
      ORDER BY total_amount DESC
    ''';

    final results = await _db.rawQuery(query, whereArgs);

    int totalAmountPaisa = 0;
    for (final row in results) {
      totalAmountPaisa += row['total_amount'] as int? ?? 0;
    }

    return results.map((row) {
      final amountPaisa = row['total_amount'] as int? ?? 0;
      final percentage = totalAmountPaisa > 0 ? (amountPaisa / totalAmountPaisa) * 100 : 0.0;

      return CategorySummary(
        categoryId: row['cat_id'] as String,
        categoryName: row['cat_name'] as String,
        iconName: row['cat_icon'] as String,
        colorHex: row['cat_color'] as String,
        amount: Money.fromPaisa(amountPaisa),
        percentage: percentage,
        transactionCount: row['trans_count'] as int? ?? 0,
      );
    }).toList();
  }

  Future<List<DailyTrend>> getDailyTrends({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final startStr = formatDate(startDate);
    final endStr = formatDate(endDate);

    final query = '''
      SELECT 
        date,
        type,
        SUM(amount) as total
      FROM ${Tables.transactions}
      WHERE date >= ? AND date <= ? AND type IN ('income', 'expense')
      GROUP BY date, type
      ORDER BY date ASC
    ''';

    final results = await _db.rawQuery(query, [startStr, endStr]);

    final Map<String, int> incomeMap = {};
    final Map<String, int> expenseMap = {};

    for (final row in results) {
      final date = row['date'] as String;
      final type = row['type'] as String;
      final total = row['total'] as int? ?? 0;

      if (type == 'income') {
        incomeMap[date] = total;
      } else if (type == 'expense') {
        expenseMap[date] = total;
      }
    }

    final List<DailyTrend> trends = [];
    var cur = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);

    while (!cur.isAfter(end)) {
      final key = formatDate(cur);
      trends.add(
        DailyTrend(
          date: cur,
          income: Money.fromPaisa(incomeMap[key] ?? 0),
          expense: Money.fromPaisa(expenseMap[key] ?? 0),
        ),
      );
      cur = cur.add(const Duration(days: 1));
    }

    return trends;
  }
}
