import '../../core/models/money.dart';

class PersonFinancialSummary {
  final String personId;
  final String personName;
  final Money totalLent;
  final Money totalBorrowed;
  final Money totalRepaidReceived;
  final Money totalRepaidPaid;

  const PersonFinancialSummary({
    required this.personId,
    required this.personName,
    this.totalLent = Money.zero,
    this.totalBorrowed = Money.zero,
    this.totalRepaidReceived = Money.zero,
    this.totalRepaidPaid = Money.zero,
  });

  /// Current outstanding principal owed to user by this person
  Money get currentReceivable {
    final diff = totalLent.paisa - totalRepaidReceived.paisa;
    return Money(diff > 0 ? diff : 0);
  }

  /// Current outstanding principal owed by user to this person
  Money get currentPayable {
    final diff = totalBorrowed.paisa - totalRepaidPaid.paisa;
    return Money(diff > 0 ? diff : 0);
  }
}
