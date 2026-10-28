import '../../core/models/money.dart';

class DashboardSummary {
  final Money openingBalance;
  final Money totalIncome;
  final Money totalExpenses;
  final Money moneyToReceive; // Total outstanding lent
  final Money moneyToPay; // Total outstanding borrowed
  final Money totalLentOutflow;
  final Money totalLendingRepaymentsInflow;
  final Money totalBorrowedInflow;
  final Money totalBorrowingRepaymentsOutflow;

  const DashboardSummary({
    this.openingBalance = Money.zero,
    this.totalIncome = Money.zero,
    this.totalExpenses = Money.zero,
    this.moneyToReceive = Money.zero,
    this.moneyToPay = Money.zero,
    this.totalLentOutflow = Money.zero,
    this.totalLendingRepaymentsInflow = Money.zero,
    this.totalBorrowedInflow = Money.zero,
    this.totalBorrowingRepaymentsOutflow = Money.zero,
  });

  /// Net income for the period (Income - Expenses)
  Money get netIncome => totalIncome - totalExpenses;

  /// Available Cash Balance =
  /// Opening Balance + Income - Expenses - LentOutflow + LendingRepaymentsInflow + BorrowedInflow - BorrowingRepaymentsOutflow
  Money get availableBalance {
    final netCashChange = totalIncome.paisa -
        totalExpenses.paisa -
        totalLentOutflow.paisa +
        totalLendingRepaymentsInflow.paisa +
        totalBorrowedInflow.paisa -
        totalBorrowingRepaymentsOutflow.paisa;
    return Money(openingBalance.paisa + netCashChange);
  }
}

class CategorySummary {
  final String categoryId;
  final String categoryName;
  final String iconName;
  final String colorHex;
  final Money amount;
  final double percentage;
  final int transactionCount;

  const CategorySummary({
    required this.categoryId,
    required this.categoryName,
    required this.iconName,
    required this.colorHex,
    required this.amount,
    required this.percentage,
    required this.transactionCount,
  });
}

class DailyTrend {
  final DateTime date;
  final Money income;
  final Money expense;

  const DailyTrend({
    required this.date,
    required this.income,
    required this.expense,
  });
}
