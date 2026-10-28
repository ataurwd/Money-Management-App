enum TransactionType {
  income,
  expense,
  moneyLent,
  moneyBorrowed,
  lendingRepayment,
  borrowingRepayment;

  String get displayName {
    switch (this) {
      case TransactionType.income:
        return 'Income';
      case TransactionType.expense:
        return 'Expense';
      case TransactionType.moneyLent:
        return 'Money Lent';
      case TransactionType.moneyBorrowed:
        return 'Money Borrowed';
      case TransactionType.lendingRepayment:
        return 'Lending Repayment Received';
      case TransactionType.borrowingRepayment:
        return 'Borrowing Repayment Paid';
    }
  }

  String get shortName {
    switch (this) {
      case TransactionType.income:
        return 'Income';
      case TransactionType.expense:
        return 'Expense';
      case TransactionType.moneyLent:
        return 'Lent';
      case TransactionType.moneyBorrowed:
        return 'Borrowed';
      case TransactionType.lendingRepayment:
        return 'Repayment Recv';
      case TransactionType.borrowingRepayment:
        return 'Repayment Paid';
    }
  }

  /// Whether this transaction is an operational revenue or expense
  bool get isOperatingIncomeOrExpense =>
      this == TransactionType.income || this == TransactionType.expense;

  /// Whether this transaction affects receivables or payables
  bool get isDebtRelated =>
      this == TransactionType.moneyLent ||
      this == TransactionType.moneyBorrowed ||
      this == TransactionType.lendingRepayment ||
      this == TransactionType.borrowingRepayment;

  /// Cash movement impact:
  /// +1 for cash inflow (income, borrowed principal received, loan repayment received)
  /// -1 for cash outflow (expense, money lent given, debt repayment paid)
  int get cashMultiplier {
    switch (this) {
      case TransactionType.income:
      case TransactionType.moneyBorrowed:
      case TransactionType.lendingRepayment:
        return 1;
      case TransactionType.expense:
      case TransactionType.moneyLent:
      case TransactionType.borrowingRepayment:
        return -1;
    }
  }

  static TransactionType fromString(String val) {
    for (final type in TransactionType.values) {
      if (type.name.toLowerCase() == val.toLowerCase()) {
        return type;
      }
    }
    // Fallback for legacy / database naming variants
    if (val == 'money_lent') return TransactionType.moneyLent;
    if (val == 'money_borrowed') return TransactionType.moneyBorrowed;
    if (val == 'lending_repayment') return TransactionType.lendingRepayment;
    if (val == 'borrowing_repayment') return TransactionType.borrowingRepayment;
    return TransactionType.expense;
  }
}

enum DebtType {
  lend,
  borrow;

  String get displayName {
    switch (this) {
      case DebtType.lend:
        return 'Money Lent (Receivable)';
      case DebtType.borrow:
        return 'Money Borrowed (Payable)';
    }
  }

  static DebtType fromString(String val) {
    if (val.toLowerCase() == 'borrow') return DebtType.borrow;
    return DebtType.lend;
  }
}
