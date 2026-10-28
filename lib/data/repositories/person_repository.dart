import 'package:sqflite_common/sqlite_api.dart';
import '../../core/models/money.dart';
import '../database/app_database.dart';
import '../database/tables.dart';
import '../models/person_model.dart';
import '../models/person_summary.dart';

class PersonRepository {
  final AppDatabase _database;

  PersonRepository(this._database);

  Database get _db => _database.database;

  Future<List<PersonModel>> getAllPeople() async {
    final maps = await _db.query(
      Tables.people,
      orderBy: 'name ASC',
    );
    return maps.map((m) => PersonModel.fromMap(m)).toList();
  }

  Future<PersonModel?> getPersonById(String id) async {
    final maps = await _db.query(
      Tables.people,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return PersonModel.fromMap(maps.first);
  }

  Future<void> insertPerson(PersonModel person) async {
    await _db.insert(
      Tables.people,
      person.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updatePerson(PersonModel person) async {
    await _db.update(
      Tables.people,
      person.toMap(),
      where: 'id = ?',
      whereArgs: [person.id],
    );
  }

  Future<void> deletePerson(String id) async {
    await _db.transaction((txn) async {
      // Delete associated transactions, debts, then the person
      await txn.delete(
        Tables.transactions,
        where: 'person_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        Tables.debts,
        where: 'person_id = ?',
        whereArgs: [id],
      );
      await txn.delete(
        Tables.people,
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<PersonFinancialSummary> getPersonFinancialSummary(String personId) async {
    final person = await getPersonById(personId);
    final personName = person?.name ?? 'Unknown';

    final lendResult = await _db.rawQuery('''
      SELECT 
        COALESCE(SUM(amount), 0) as total_amount,
        COALESCE(SUM(repaid_amount), 0) as total_repaid
      FROM ${Tables.debts}
      WHERE person_id = ? AND type = 'lend'
    ''', [personId]);

    final borrowResult = await _db.rawQuery('''
      SELECT 
        COALESCE(SUM(amount), 0) as total_amount,
        COALESCE(SUM(repaid_amount), 0) as total_repaid
      FROM ${Tables.debts}
      WHERE person_id = ? AND type = 'borrow'
    ''', [personId]);

    final totalLentPaisa = lendResult.first['total_amount'] as int? ?? 0;
    final totalRepaidReceivedPaisa = lendResult.first['total_repaid'] as int? ?? 0;

    final totalBorrowedPaisa = borrowResult.first['total_amount'] as int? ?? 0;
    final totalRepaidPaidPaisa = borrowResult.first['total_repaid'] as int? ?? 0;

    return PersonFinancialSummary(
      personId: personId,
      personName: personName,
      totalLent: Money.fromPaisa(totalLentPaisa),
      totalBorrowed: Money.fromPaisa(totalBorrowedPaisa),
      totalRepaidReceived: Money.fromPaisa(totalRepaidReceivedPaisa),
      totalRepaidPaid: Money.fromPaisa(totalRepaidPaidPaisa),
    );
  }

  Future<List<PersonFinancialSummary>> getAllPeopleFinancialSummaries() async {
    final people = await getAllPeople();
    final List<PersonFinancialSummary> summaries = [];
    for (final person in people) {
      final summary = await getPersonFinancialSummary(person.id);
      summaries.add(summary);
    }
    return summaries;
  }
}
