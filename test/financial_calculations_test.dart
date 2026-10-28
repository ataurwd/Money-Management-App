import 'package:flutter_test/flutter_test.dart';
import 'package:hisab/core/models/money.dart';
import 'package:hisab/data/models/enums.dart';
import 'package:hisab/data/models/summary_model.dart';

void main() {
  group('Money Value Object Tests', () {
    test('Constructs from Taka and Paisa accurately', () {
      final m1 = Money.fromTaka(1250);
      expect(m1.paisa, 125000);
      expect(m1.asTaka, 1250.0);

      final m2 = Money.fromTaka(1250.50);
      expect(m2.paisa, 125050);
      expect(m2.asTaka, 1250.50);

      final m3 = Money.fromPaisa(1550000);
      expect(m3.asTaka, 15500.0);
    });

    test('Addition, Subtraction, and Negation without floating point error', () {
      final a = Money.fromTaka(100.10);
      final b = Money.fromTaka(200.20);
      final sum = a + b;
      expect(sum.asTaka, 300.30);
      expect(sum.paisa, 30030);

      final diff = b - a;
      expect(diff.asTaka, 100.10);

      final neg = -a;
      expect(neg.paisa, -10010);
      expect(neg.isNegative, true);
    });

    test('Parses strings reliably', () {
      expect(Money.parse('1250').paisa, 125000);
      expect(Money.parse('1250.75').paisa, 125075);
      expect(Money.parse('৳1,250.50').paisa, 125050);
      expect(Money.parse('invalid').paisa, 0);
    });

    test('Formats according to Bangladeshi currency conventions', () {
      expect(Money.fromTaka(1250).format(), '৳1,250.00');
      expect(Money.fromTaka(15500).format(), '৳15,500.00');
      expect(Money.fromTaka(0).format(), '৳0.00');
      expect(Money.fromTaka(-500).format(), '-৳500.00');
      expect(Money.fromTaka(1250.50).format(includeSymbol: false), '1,250.50');
    });

    test('Comparison operators work correctly', () {
      final low = Money.fromTaka(100);
      final high = Money.fromTaka(200);
      expect(low < high, true);
      expect(high > low, true);
      expect(low <= low, true);
      expect(high >= low, true);
      expect(low == Money.fromTaka(100), true);
    });
  });

  group('Dashboard and Financial Formula Verification', () {
    test('Calculates available balance, net income, receivables, and payables correctly', () {
      // Scenario from prompt:
      // Opening Balance: ৳10,000
      // Income: ৳45,000 (Salary) + ৳15,000 (Freelancing) = ৳60,000
      // Expenses: ৳12,000
      // Lending to Rahim: ৳5,000 (cash outflow)
      // Rahim repayment received: ৳2,000 (cash inflow)
      // Outstanding receivable from Rahim: ৳3,000
      // Borrowed from Karim: ৳10,000 (cash inflow)
      // Repaid to Karim: ৳4,000 (cash outflow)
      // Outstanding payable to Karim: ৳6,000

      final summary = DashboardSummary(
        openingBalance: Money.fromTaka(10000),
        totalIncome: Money.fromTaka(60000),
        totalExpenses: Money.fromTaka(12000),
        totalLentOutflow: Money.fromTaka(5000),
        totalLendingRepaymentsInflow: Money.fromTaka(2000),
        totalBorrowedInflow: Money.fromTaka(10000),
        totalBorrowingRepaymentsOutflow: Money.fromTaka(4000),
        moneyToReceive: Money.fromTaka(3000),
        moneyToPay: Money.fromTaka(6000),
      );

      // Net Income = Income - Expenses = 60,000 - 12,000 = 48,000
      expect(summary.netIncome, Money.fromTaka(48000));

      // Available Cash Balance =
      // 10,000 (opening) + 60,000 (income) - 12,000 (expenses) - 5,000 (lent) + 2,000 (repaid rec) + 10,000 (borrowed) - 4,000 (repaid paid)
      // = 61,000
      expect(summary.availableBalance, Money.fromTaka(61000));

      // Receivables and Payables
      expect(summary.moneyToReceive, Money.fromTaka(3000));
      expect(summary.moneyToPay, Money.fromTaka(6000));
    });

    test('Transaction cash multipliers match accounting rules', () {
      expect(TransactionType.income.cashMultiplier, 1);
      expect(TransactionType.expense.cashMultiplier, -1);
      expect(TransactionType.moneyLent.cashMultiplier, -1);
      expect(TransactionType.moneyBorrowed.cashMultiplier, 1);
      expect(TransactionType.lendingRepayment.cashMultiplier, 1);
      expect(TransactionType.borrowingRepayment.cashMultiplier, -1);
    });
  });
}
