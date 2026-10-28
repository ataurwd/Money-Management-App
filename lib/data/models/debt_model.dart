import '../../core/models/money.dart';
import 'enums.dart';

class DebtModel {
  final String id;
  final String personId;
  final String? personName;
  final DebtType type;
  final Money amount; // Principal amount
  final Money repaidAmount; // Sum of repayments made
  final DateTime date;
  final DateTime? dueDate;
  final String? note;
  final int createdAt;
  final int updatedAt;

  const DebtModel({
    required this.id,
    required this.personId,
    this.personName,
    required this.type,
    required this.amount,
    this.repaidAmount = Money.zero,
    required this.date,
    this.dueDate,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  /// The remaining amount owed.
  /// If I lent ৳5,000 and ৳2,000 was repaid, outstanding is ৳3,000.
  Money get outstandingAmount {
    final remaining = amount.paisa - repaidAmount.paisa;
    return Money(remaining > 0 ? remaining : 0);
  }

  /// True when full repayment has been satisfied
  bool get isSettled => outstandingAmount.isZero;

  /// Progress of repayment from 0.0 to 1.0
  double get repaymentProgress {
    if (amount.paisa <= 0) return 1.0;
    final progress = repaidAmount.paisa / amount.paisa;
    return progress.clamp(0.0, 1.0);
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'person_id': personId,
      'type': type.name,
      'amount': amount.paisa,
      'repaid_amount': repaidAmount.paisa,
      'date': date.toIso8601String(),
      'due_date': dueDate?.toIso8601String(),
      'note': note,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory DebtModel.fromMap(Map<String, dynamic> map, {String? personName}) {
    return DebtModel(
      id: map['id'] as String,
      personId: map['person_id'] as String,
      personName: personName ?? (map['person_name'] as String?),
      type: DebtType.fromString(map['type'] as String),
      amount: Money.fromPaisa(map['amount'] as int),
      repaidAmount: Money.fromPaisa(map['repaid_amount'] as int? ?? 0),
      date: DateTime.parse(map['date'] as String),
      dueDate: map['due_date'] != null ? DateTime.parse(map['due_date'] as String) : null,
      note: map['note'] as String?,
      createdAt: map['created_at'] as int,
      updatedAt: map['updated_at'] as int,
    );
  }

  DebtModel copyWith({
    String? id,
    String? personId,
    String? personName,
    DebtType? type,
    Money? amount,
    Money? repaidAmount,
    DateTime? date,
    DateTime? dueDate,
    String? note,
    int? createdAt,
    int? updatedAt,
  }) {
    return DebtModel(
      id: id ?? this.id,
      personId: personId ?? this.personId,
      personName: personName ?? this.personName,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      repaidAmount: repaidAmount ?? this.repaidAmount,
      date: date ?? this.date,
      dueDate: dueDate ?? this.dueDate,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
