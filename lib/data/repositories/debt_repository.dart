import 'package:sqflite_common/sqlite_api.dart';
import 'package:uuid/uuid.dart';
import '../../core/models/money.dart';
import '../database/app_database.dart';
import '../database/tables.dart';
import '../models/debt_model.dart';
import '../models/enums.dart';

class DebtRepository {
  final AppDatabase _database;
  static const _uuid = Uuid();

  DebtRepository(this._database);

  Database get _db => _database.database;

  Future<List<DebtModel>> getAllDebts({
    DebtType? type,
    bool? isSettled,
    String? personId,
  }) async {
    final whereClauses = <String>[];
    final whereArgs = <dynamic>[];

    if (type != null) {
      whereClauses.add('d.type = ?');
      whereArgs.add(type.name);
    }

    if (personId != null) {
      whereClauses.add('d.person_id = ?');
      whereArgs.add(personId);
    }

    if (isSettled != null) {
      if (isSettled) {
        whereClauses.add('(d.amount - d.repaid_amount) <= 0');
      } else {
        whereClauses.add('(d.amount - d.repaid_amount) > 0');
      }
    }

    final whereString = whereClauses.isNotEmpty ? 'WHERE ${whereClauses.join(' AND ')}' : '';

    final query = '''
      SELECT 
        d.*,
        p.name as person_name
      FROM ${Tables.debts} d
      LEFT JOIN ${Tables.people} p ON d.person_id = p.id
      $whereString
      ORDER BY d.date DESC, d.created_at DESC
    ''';

    final results = await _db.rawQuery(query, whereArgs);
    return results.map((m) => DebtModel.fromMap(m)).toList();
  }

  Future<DebtModel?> getDebtById(String id) async {
    final query = '''
      SELECT 
        d.*,
        p.name as person_name
      FROM ${Tables.debts} d
      LEFT JOIN ${Tables.people} p ON d.person_id = p.id
      WHERE d.id = ?
      LIMIT 1
    ''';

    final results = await _db.rawQuery(query, [id]);
    if (results.isEmpty) return null;
    return DebtModel.fromMap(results.first);
  }

  Future<void> insertDebt(
    DebtModel debt, {
    bool createInitialTransaction = true,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    await _db.transaction((txn) async {
      await txn.insert(
        Tables.debts,
        debt.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      if (createInitialTransaction) {
        final transType = debt.type == DebtType.lend
            ? TransactionType.moneyLent
            : TransactionType.moneyBorrowed;

        await txn.insert(
          Tables.transactions,
          {
            'id': _uuid.v4(),
            'type': transType.name,
            'amount': debt.amount.paisa,
            'date': debt.date.toIso8601String(),
            'time': null,
            'category_id': null,
            'person_id': debt.personId,
            'debt_id': debt.id,
            'note': debt.note,
            'created_at': now,
            'updated_at': now,
          },
        );
      }
    });
  }

  Future<void> updateDebt(DebtModel debt) async {
    await _db.transaction((txn) async {
      await txn.update(
        Tables.debts,
        debt.toMap(),
        where: 'id = ?',
        whereArgs: [debt.id],
      );

      // Also update the principal transaction amount if found
      final initialTransType = debt.type == DebtType.lend
          ? TransactionType.moneyLent.name
          : TransactionType.moneyBorrowed.name;

      await txn.update(
        Tables.transactions,
        {
          'amount': debt.amount.paisa,
          'date': debt.date.toIso8601String(),
          'note': debt.note,
          'person_id': debt.personId,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
        },
        where: 'debt_id = ? AND type = ?',
        whereArgs: [debt.id, initialTransType],
      );
    });
  }

  Future<void> deleteDebt(String id) async {
    await _db.transaction((txn) async {
      await txn.delete(
        Tables.transactions,
        where: 'debt_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        Tables.debts,
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  /// Records a repayment for a given debt atomically and validates that it does not exceed outstanding balance
  Future<void> recordRepayment({
    required String debtId,
    required Money amount,
    required DateTime date,
    String? time,
    String? note,
  }) async {
    if (amount.paisa <= 0) {
      throw ArgumentError('Repayment amount must be greater than zero.');
    }

    await _db.transaction((txn) async {
      final results = await txn.query(
        Tables.debts,
        where: 'id = ?',
        whereArgs: [debtId],
        limit: 1,
      );

      if (results.isEmpty) {
        throw ArgumentError('Debt record not found with id: $debtId');
      }

      final debtMap = results.first;
      final principal = debtMap['amount'] as int;
      final currentRepaid = debtMap['repaid_amount'] as int? ?? 0;
      final debtTypeStr = debtMap['type'] as String;
      final personId = debtMap['person_id'] as String;
      final remainingOutstanding = principal - currentRepaid;

      if (amount.paisa > remainingOutstanding) {
        final remainingMoney = Money.fromPaisa(remainingOutstanding);
        throw ArgumentError(
          'Repayment of ${amount.format()} exceeds outstanding balance of ${remainingMoney.format()}.',
        );
      }

      final newRepaid = currentRepaid + amount.paisa;
      final now = DateTime.now().millisecondsSinceEpoch;

      // Update debt repaid amount
      await txn.update(
        Tables.debts,
        {
          'repaid_amount': newRepaid,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [debtId],
      );

      // Insert corresponding repayment transaction
      final repaymentType = debtTypeStr == 'lend'
          ? TransactionType.lendingRepayment
          : TransactionType.borrowingRepayment;

      await txn.insert(
        Tables.transactions,
        {
          'id': _uuid.v4(),
          'type': repaymentType.name,
          'amount': amount.paisa,
          'date': date.toIso8601String(),
          'time': time,
          'category_id': null,
          'person_id': personId,
          'debt_id': debtId,
          'note': note,
          'created_at': now,
          'updated_at': now,
        },
      );
    });
  }

  /// Recalculates repaid amount for a debt based on actual transactions
  Future<void> recalculateDebtRepaidAmount(DatabaseExecutor txn, String debtId) async {
    final result = await txn.rawQuery('''
      SELECT COALESCE(SUM(amount), 0) as total_repaid
      FROM ${Tables.transactions}
      WHERE debt_id = ? AND type IN ('${TransactionType.lendingRepayment.name}', '${TransactionType.borrowingRepayment.name}')
    ''', [debtId]);

    final totalRepaid = result.first['total_repaid'] as int? ?? 0;

    await txn.update(
      Tables.debts,
      {
        'repaid_amount': totalRepaid,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [debtId],
    );
  }

  Future<Money> getTotalReceivables() async {
    final result = await _db.rawQuery('''
      SELECT COALESCE(SUM(amount - repaid_amount), 0) as total
      FROM ${Tables.debts}
      WHERE type = 'lend' AND (amount - repaid_amount) > 0
    ''');
    final total = result.first['total'] as int? ?? 0;
    return Money.fromPaisa(total);
  }

  Future<Money> getTotalPayables() async {
    final result = await _db.rawQuery('''
      SELECT COALESCE(SUM(amount - repaid_amount), 0) as total
      FROM ${Tables.debts}
      WHERE type = 'borrow' AND (amount - repaid_amount) > 0
    ''');
    final total = result.first['total'] as int? ?? 0;
    return Money.fromPaisa(total);
  }
}
