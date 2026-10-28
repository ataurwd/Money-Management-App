import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../data/models/enums.dart';
import '../../transactions/screens/add_edit_transaction_screen.dart';
import '../../transactions/widgets/transaction_tile.dart';

class DashboardScreen extends ConsumerWidget {
  final VoidCallback onNavigateToHistory;
  final VoidCallback onNavigateToPeople;
  final VoidCallback onNavigateToSettings;

  const DashboardScreen({
    super.key,
    required this.onNavigateToHistory,
    required this.onNavigateToPeople,
    required this.onNavigateToSettings,
  });

  void _openAddTransaction(BuildContext context, TransactionType type) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddEditTransactionScreen(initialType: type),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final recentTransAsync = ref.watch(recentTransactionsProvider);
    final now = DateTime.now();
    final dateFormatted = DateFormat('EEEE, d MMMM yyyy').format(now);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            refreshFinancialData(ref);
          },
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              // Header with Branding, Date, Theme Toggle, and Settings Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hisab',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              Text(
                                'Every Taka, Accounted For.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.6),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        dateFormatted,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      IconButton.filledTonal(
                        icon: Icon(
                          isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          size: 20,
                        ),
                        onPressed: () {
                          ref.read(themeModeProvider.notifier).toggleTheme();
                        },
                        tooltip: 'Toggle Theme',
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        icon: const Icon(Icons.settings_outlined, size: 20),
                        onPressed: onNavigateToSettings,
                        tooltip: 'Settings',
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Summary Cards
              summaryAsync.when(
                data: (summary) {
                  return Column(
                    children: [
                      // Available Balance Hero Card
                      Card(
                        color: theme.colorScheme.primary,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Available Balance',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: Colors.white.withValues(alpha: 0.85),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'Cash & Bank',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  summary.availableBalance.format(),
                                  style: theme.textTheme.headlineMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Opening Balance: ${summary.openingBalance.format()}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Income & Expense 2-Column Grid
                      Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              title: 'Total Income',
                              amount: summary.totalIncome,
                              icon: Icons.trending_up_rounded,
                              accentColor: AppColors.incomeGreen,
                              subtitle: 'Net: ${summary.netIncome.format()}',
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StatCard(
                              title: 'Total Expenses',
                              amount: summary.totalExpenses,
                              icon: Icons.trending_down_rounded,
                              accentColor: AppColors.expenseRed,
                              subtitle:
                                  '${summary.totalExpenses.isZero ? '0' : ''} spent',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Receivables & Payables 2-Column Grid
                      Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              title: 'To Receive',
                              amount: summary.moneyToReceive,
                              icon: Icons.call_received_rounded,
                              accentColor: AppColors.lendPurple,
                              subtitle: 'Outstanding Lent',
                              onTap: onNavigateToPeople,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StatCard(
                              title: 'To Pay',
                              amount: summary.moneyToPay,
                              icon: Icons.arrow_outward_rounded,
                              accentColor: AppColors.borrowAmber,
                              subtitle: 'Outstanding Debt',
                              onTap: onNavigateToPeople,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (err, _) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Error loading balances: $err'),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Quick Actions Section
              Text(
                'Quick Actions',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _QuickActionButton(
                      icon: Icons.remove_circle_outline_rounded,
                      label: 'Expense',
                      color: AppColors.expenseRed,
                      onTap: () =>
                          _openAddTransaction(context, TransactionType.expense),
                    ),
                    const SizedBox(width: 10),
                    _QuickActionButton(
                      icon: Icons.add_circle_outline_rounded,
                      label: 'Income',
                      color: AppColors.incomeGreen,
                      onTap: () =>
                          _openAddTransaction(context, TransactionType.income),
                    ),
                    const SizedBox(width: 10),
                    _QuickActionButton(
                      icon: Icons.arrow_outward_rounded,
                      label: 'Give (Lend)',
                      color: AppColors.lendPurple,
                      onTap: () => _openAddTransaction(
                          context, TransactionType.moneyLent),
                    ),
                    const SizedBox(width: 10),
                    _QuickActionButton(
                      icon: Icons.call_received_rounded,
                      label: 'Borrow',
                      color: AppColors.borrowAmber,
                      onTap: () => _openAddTransaction(
                          context, TransactionType.moneyBorrowed),
                    ),
                    const SizedBox(width: 10),
                    _QuickActionButton(
                      icon: Icons.receipt_long_rounded,
                      label: 'Ledger',
                      color: theme.colorScheme.primary,
                      onTap: onNavigateToPeople,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Recent Transactions Header & List
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Transactions',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: onNavigateToHistory,
                    child: const Text('See All'),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              recentTransAsync.when(
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return EmptyStateView(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'No Transactions Recorded Yet',
                      message:
                          'Track your income, daily expenses, lending, and borrowing all in one place.',
                      actionLabel: 'Load Sample Data',
                      onAction: () async {
                        final seeder = ref.read(demoDataServiceProvider);
                        await seeder.loadSampleData();
                        refreshFinancialData(ref);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Sample demo data loaded successfully!'),
                              backgroundColor: Color(0xFF16A34A),
                            ),
                          );
                        }
                      },
                    );
                  }

                  return Column(
                    children: transactions.map((t) {
                      return TransactionTile(
                        transaction: t,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => AddEditTransactionScreen(
                                existingTransaction: t,
                              ),
                            ),
                          );
                        },
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (err, _) => Text('Error loading transactions: $err'),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddTransaction(context, TransactionType.expense),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Transaction'),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: isDark ? 0.18 : 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: color.withValues(alpha: isDark ? 0.3 : 0.2),
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
