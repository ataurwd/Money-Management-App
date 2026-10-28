import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/icon_helper.dart';
import '../../../core/widgets/stat_card.dart';
import '../../../data/models/summary_model.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _periodType = 'Monthly'; // Daily, Weekly, Monthly, Yearly, Custom
  DateTime _referenceDate = DateTime.now();
  DateTimeRange? _customRange;

  void _navigatePeriod(int direction) {
    setState(() {
      if (_periodType == 'Daily') {
        _referenceDate = _referenceDate.add(Duration(days: direction));
      } else if (_periodType == 'Weekly') {
        _referenceDate = _referenceDate.add(Duration(days: direction * 7));
      } else if (_periodType == 'Monthly') {
        _referenceDate = DateTime(
          _referenceDate.year,
          _referenceDate.month + direction,
          1,
        );
      } else if (_periodType == 'Yearly') {
        _referenceDate = DateTime(
          _referenceDate.year + direction,
          1,
          1,
        );
      }
    });
  }

  (DateTime, DateTime) _calculateRange() {
    if (_periodType == 'Custom' && _customRange != null) {
      return (_customRange!.start, _customRange!.end);
    }

    if (_periodType == 'Daily') {
      final start = DateTime(
        _referenceDate.year,
        _referenceDate.month,
        _referenceDate.day,
      );
      final end = start;
      return (start, end);
    } else if (_periodType == 'Weekly') {
      final monday = _referenceDate.subtract(
        Duration(days: _referenceDate.weekday - 1),
      );
      final start = DateTime(monday.year, monday.month, monday.day);
      final end = start.add(const Duration(days: 6));
      return (start, end);
    } else if (_periodType == 'Yearly') {
      final start = DateTime(_referenceDate.year, 1, 1);
      final end = DateTime(_referenceDate.year, 12, 31);
      return (start, end);
    } else {
      // Monthly default
      final start = DateTime(_referenceDate.year, _referenceDate.month, 1);
      final end = DateTime(_referenceDate.year, _referenceDate.month + 1, 0);
      return (start, end);
    }
  }

  String _formatPeriodLabel(DateTime start, DateTime end) {
    if (_periodType == 'Daily') {
      return DateFormat('EEE, d MMMM yyyy').format(start);
    } else if (_periodType == 'Weekly') {
      return '${DateFormat('d MMM').format(start)} - ${DateFormat('d MMM yyyy').format(end)}';
    } else if (_periodType == 'Yearly') {
      return DateFormat('yyyy').format(start);
    } else if (_periodType == 'Custom') {
      return '${DateFormat('d MMM yyyy').format(start)} - ${DateFormat('d MMM yyyy').format(end)}';
    } else {
      return DateFormat('MMMM yyyy').format(start);
    }
  }

  Future<void> _pickCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _periodType = 'Custom';
        _customRange = picked;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final (startDate, endDate) = _calculateRange();
    final periodLabel = _formatPeriodLabel(startDate, endDate);

    final transRepo = ref.watch(transactionRepositoryProvider);
    final openingBalance = ref.watch(openingBalanceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
      ),
      body: FutureBuilder(
        future: Future.wait([
          transRepo.getDashboardSummary(
            startDate: startDate,
            endDate: endDate,
            openingBalance: openingBalance,
          ),
          transRepo.getCategorySummaries(
            type: 'expense',
            startDate: startDate,
            endDate: endDate,
          ),
          transRepo.getCategorySummaries(
            type: 'income',
            startDate: startDate,
            endDate: endDate,
          ),
          transRepo.getDailyTrends(
            startDate: startDate,
            endDate: endDate,
          ),
        ]),
        builder: (context, AsyncSnapshot<List<dynamic>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error loading report: ${snapshot.error}'));
          }

          final summary = snapshot.data![0] as DashboardSummary;
          final expenseCategories =
              snapshot.data![1] as List<CategorySummary>;
          final incomeCategories =
              snapshot.data![2] as List<CategorySummary>;
          final dailyTrends = snapshot.data![3] as List<DailyTrend>;

          final hasTransactions =
              !summary.totalIncome.isZero || !summary.totalExpenses.isZero;

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              // Period Selector Tabs
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final p in [
                      'Daily',
                      'Weekly',
                      'Monthly',
                      'Yearly',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          label: Text(p),
                          selected: _periodType == p,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _periodType = p;
                              });
                            }
                          },
                        ),
                      ),
                    ChoiceChip(
                      label: const Text('Custom Range'),
                      selected: _periodType == 'Custom',
                      onSelected: (_) => _pickCustomRange(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Period Navigator Bar
              Card(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left_rounded),
                        onPressed: _periodType == 'Custom'
                            ? null
                            : () => _navigatePeriod(-1),
                      ),
                      Text(
                        periodLabel,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right_rounded),
                        onPressed: _periodType == 'Custom'
                            ? null
                            : () => _navigatePeriod(1),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Overview Cards
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Income',
                      amount: summary.totalIncome,
                      icon: Icons.trending_up_rounded,
                      accentColor: AppColors.incomeGreen,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      title: 'Expenses',
                      amount: summary.totalExpenses,
                      icon: Icons.trending_down_rounded,
                      accentColor: AppColors.expenseRed,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      title: 'Net Profit/Loss',
                      amount: summary.netIncome,
                      icon: Icons.account_balance_rounded,
                      accentColor: summary.netIncome.isNegative
                          ? AppColors.expenseRed
                          : AppColors.incomeGreen,
                      subtitle: 'Income - Expenses',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      title: 'Cash Balance',
                      amount: summary.availableBalance,
                      icon: Icons.savings_rounded,
                      accentColor: AppColors.balanceBlue,
                      subtitle: 'Including Opening & Debts',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              if (!hasTransactions) ...[
                const EmptyStateView(
                  icon: Icons.insert_chart_outlined_rounded,
                  title: 'No Data for This Period',
                  message:
                      'There are no income or expense transactions recorded in the selected date range.',
                ),
              ] else ...[
                // Highest Expense Category Highlight
                if (expenseCategories.isNotEmpty) ...[
                  Card(
                    color: AppColors.expenseRed.withValues(alpha: isDark ? 0.2 : 0.08),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.expenseRed.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              IconHelper.getIcon(expenseCategories.first.iconName),
                              color: AppColors.expenseRed,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Top Spending Category',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.expenseRed,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  expenseCategories.first.categoryName,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            expenseCategories.first.amount.format(),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.expenseRed,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // Trend Bar Chart (Income vs Expense)
                if (dailyTrends.isNotEmpty && dailyTrends.length <= 31) ...[
                  Text(
                    'Daily Trend (Income vs Expense)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              _buildLegendItem('Income', AppColors.incomeGreen),
                              const SizedBox(width: 16),
                              _buildLegendItem('Expense', AppColors.expenseRed),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 180,
                            child: BarChart(
                              BarChartData(
                                alignment: BarChartAlignment.spaceAround,
                                titlesData: FlTitlesData(
                                  leftTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  rightTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  topTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      getTitlesWidget: (val, meta) {
                                        final idx = val.toInt();
                                        if (idx >= 0 && idx < dailyTrends.length) {
                                          if (dailyTrends.length > 10 && idx % 3 != 0) {
                                            return const SizedBox.shrink();
                                          }
                                          return Text(
                                            '${dailyTrends[idx].date.day}',
                                            style: const TextStyle(fontSize: 10),
                                          );
                                        }
                                        return const SizedBox.shrink();
                                      },
                                    ),
                                  ),
                                ),
                                gridData: const FlGridData(show: false),
                                borderData: FlBorderData(show: false),
                                barGroups: List.generate(dailyTrends.length, (idx) {
                                  final t = dailyTrends[idx];
                                  return BarChartGroupData(
                                    x: idx,
                                    barRods: [
                                      BarChartRodData(
                                        toY: t.income.asTaka,
                                        color: AppColors.incomeGreen,
                                        width: 6,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      BarChartRodData(
                                        toY: t.expense.asTaka,
                                        color: AppColors.expenseRed,
                                        width: 6,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ],
                                  );
                                }),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Expense Breakdown Section with Pie Chart
                if (expenseCategories.isNotEmpty) ...[
                  Text(
                    'Expense Breakdown',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 160,
                            child: PieChart(
                              PieChartData(
                                sectionsSpace: 2,
                                centerSpaceRadius: 36,
                                sections: expenseCategories.map((c) {
                                  final color = IconHelper.parseColor(c.colorHex);
                                  return PieChartSectionData(
                                    value: c.amount.asTaka,
                                    color: color,
                                    title: '${c.percentage.toStringAsFixed(0)}%',
                                    radius: 40,
                                    titleStyle: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                          const Divider(height: 24),
                          ...expenseCategories.map((c) {
                            final color = IconHelper.parseColor(c.colorHex);
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      c.categoryName,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                  Text(
                                    '${c.percentage.toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.6),
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    c.amount.format(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Income Breakdown Section
                if (incomeCategories.isNotEmpty) ...[
                  Text(
                    'Income Breakdown',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: incomeCategories.map((c) {
                          final color = IconHelper.parseColor(c.colorHex);
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    IconHelper.getIcon(c.iconName),
                                    color: color,
                                    size: 18,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.categoryName,
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        '${c.transactionCount} transaction${c.transactionCount == 1 ? '' : 's'}',
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          fontSize: 11,
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  c.amount.format(),
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.incomeGreen,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
