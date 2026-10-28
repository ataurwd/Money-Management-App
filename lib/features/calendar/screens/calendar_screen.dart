import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/models/money.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/transaction_filter.dart';
import '../../../data/models/transaction_model.dart';
import '../../transactions/screens/add_edit_transaction_screen.dart';
import '../../transactions/widgets/transaction_tile.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _selectedDate = DateTime.now();

  void _changeDay(int offset) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: offset));
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final transRepo = ref.watch(transactionRepositoryProvider);
    final startOfDay = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar View'),
      ),
      body: FutureBuilder<List<TransactionModel>>(
        future: transRepo.getTransactions(
          filter: TransactionFilter(
            startDate: startOfDay,
            endDate: startOfDay,
          ),
        ),
        builder: (context, snapshot) {
          final transactions = snapshot.data ?? [];
          final isLoading = snapshot.connectionState == ConnectionState.waiting;

          int dayIncomePaisa = 0;
          int dayExpensePaisa = 0;
          for (final t in transactions) {
            if (t.type == TransactionType.income) {
              dayIncomePaisa += t.amount.paisa;
            } else if (t.type == TransactionType.expense) {
              dayExpensePaisa += t.amount.paisa;
            }
          }
          final dayIncome = Money.fromPaisa(dayIncomePaisa);
          final dayExpense = Money.fromPaisa(dayExpensePaisa);
          final dayNet = dayIncome - dayExpense;

          return Column(
            children: [
              // Date Navigation Bar
              Card(
                margin: const EdgeInsets.all(16),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded),
                        onPressed: () => _changeDay(-1),
                      ),
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                DateFormat('EEEE, d MMMM yyyy')
                                    .format(_selectedDate),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded),
                        onPressed: () => _changeDay(1),
                      ),
                    ],
                  ),
                ),
              ),

              // Day Summary Stat Card
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.incomeGreen
                              .withValues(alpha: isDark ? 0.2 : 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Income',
                              style: TextStyle(
                                color: AppColors.incomeGreen,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              dayIncome.format(),
                              style: TextStyle(
                                color: AppColors.incomeGreen,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.expenseRed
                              .withValues(alpha: isDark ? 0.2 : 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Expenses',
                              style: TextStyle(
                                color: AppColors.expenseRed,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              dayExpense.format(),
                              style: TextStyle(
                                color: AppColors.expenseRed,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.balanceBlue
                              .withValues(alpha: isDark ? 0.2 : 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Day Net',
                              style: TextStyle(
                                color: AppColors.balanceBlue,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              dayNet.format(),
                              style: TextStyle(
                                color: AppColors.balanceBlue,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Divider(height: 1),

              // Transactions for this day
              Expanded(
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : transactions.isEmpty
                        ? EmptyStateView(
                            icon: Icons.event_busy_rounded,
                            title: 'No Transactions',
                            message:
                                'No income, expense, or lending/borrowing activity on this date.',
                            actionLabel: 'Add for this day',
                            onAction: () {
                              Navigator.of(context)
                                  .push(
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          AddEditTransactionScreen(
                                        initialType: TransactionType.expense,
                                      ),
                                    ),
                                  )
                                  .then((_) => setState(() {}));
                            },
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: transactions.length,
                            itemBuilder: (context, index) {
                              final t = transactions[index];
                              return TransactionTile(
                                transaction: t,
                                onTap: () {
                                  Navigator.of(context)
                                      .push(
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              AddEditTransactionScreen(
                                            existingTransaction: t,
                                          ),
                                        ),
                                      )
                                      .then((_) => setState(() {}));
                                },
                              );
                            },
                          ),
              ),
            ],
          );
        },
      ),
    );
  }
}
