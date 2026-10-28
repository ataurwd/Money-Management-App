import '../../core/models/money.dart';
import 'enums.dart';

class TransactionFilter {
  final Set<TransactionType>? types;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? categoryId;
  final String? personId;
  final String? searchQuery;
  final Money? minAmount;
  final Money? maxAmount;

  const TransactionFilter({
    this.types,
    this.startDate,
    this.endDate,
    this.categoryId,
    this.personId,
    this.searchQuery,
    this.minAmount,
    this.maxAmount,
  });

  bool get isEmpty =>
      types == null &&
      startDate == null &&
      endDate == null &&
      categoryId == null &&
      personId == null &&
      (searchQuery == null || searchQuery!.trim().isEmpty) &&
      minAmount == null &&
      maxAmount == null;

  TransactionFilter copyWith({
    Set<TransactionType>? types,
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    String? personId,
    String? searchQuery,
    Money? minAmount,
    Money? maxAmount,
    bool clearDates = false,
    bool clearTypes = false,
  }) {
    return TransactionFilter(
      types: clearTypes ? null : (types ?? this.types),
      startDate: clearDates ? null : (startDate ?? this.startDate),
      endDate: clearDates ? null : (endDate ?? this.endDate),
      categoryId: categoryId ?? this.categoryId,
      personId: personId ?? this.personId,
      searchQuery: searchQuery ?? this.searchQuery,
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
    );
  }
}
