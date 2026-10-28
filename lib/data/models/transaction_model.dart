import '../../core/models/money.dart';
import 'enums.dart';

class TransactionModel {
  final String id;
  final TransactionType type;
  final Money amount;
  final DateTime date;
  final String? time;
  final String? categoryId;
  final String? categoryName;
  final String? categoryIcon;
  final String? categoryColor;
  final String? personId;
  final String? personName;
  final String? debtId;
  final String? note;
  final int createdAt;
  final int updatedAt;

  const TransactionModel({
    required this.id,
    required this.type,
    required this.amount,
    required this.date,
    this.time,
    this.categoryId,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
    this.personId,
    this.personName,
    this.debtId,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Cash impact: positive for money received/cash added, negative for money spent/given out
  Money get cashImpact => Money(amount.paisa * type.cashMultiplier);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type.name,
      'amount': amount.paisa,
      'date': date.toIso8601String(),
      'time': time,
      'category_id': categoryId,
      'person_id': personId,
      'debt_id': debtId,
      'note': note,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory TransactionModel.fromMap(
    Map<String, dynamic> map, {
    String? categoryName,
    String? categoryIcon,
    String? categoryColor,
    String? personName,
  }) {
    return TransactionModel(
      id: map['id'] as String,
      type: TransactionType.fromString(map['type'] as String),
      amount: Money.fromPaisa(map['amount'] as int),
      date: DateTime.parse(map['date'] as String),
      time: map['time'] as String?,
      categoryId: map['category_id'] as String?,
      categoryName: categoryName ?? (map['category_name'] as String?),
      categoryIcon: categoryIcon ?? (map['category_icon'] as String?),
      categoryColor: categoryColor ?? (map['category_color'] as String?),
      personId: map['person_id'] as String?,
      personName: personName ?? (map['person_name'] as String?),
      debtId: map['debt_id'] as String?,
      note: map['note'] as String?,
      createdAt: map['created_at'] as int,
      updatedAt: map['updated_at'] as int,
    );
  }

  TransactionModel copyWith({
    String? id,
    TransactionType? type,
    Money? amount,
    DateTime? date,
    String? time,
    String? categoryId,
    String? categoryName,
    String? categoryIcon,
    String? categoryColor,
    String? personId,
    String? personName,
    String? debtId,
    String? note,
    int? createdAt,
    int? updatedAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      time: time ?? this.time,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      categoryIcon: categoryIcon ?? this.categoryIcon,
      categoryColor: categoryColor ?? this.categoryColor,
      personId: personId ?? this.personId,
      personName: personName ?? this.personName,
      debtId: debtId ?? this.debtId,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
