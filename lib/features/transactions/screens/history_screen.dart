import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../app/providers.dart';
import '../../../core/models/money.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/transaction_model.dart';
import '../widgets/transaction_tile.dart';
import 'add_edit_transaction_screen.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _searchController = TextEditingController();
  String _datePreset = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyDatePreset(String preset) {
    final now = DateTime.now();
    DateTime? start;
    DateTime? end;

    if (preset == 'Today') {
      start = DateTime(now.year, now.month, now.day);
      end = DateTime(now.year, now.month, now.day);
    } else if (preset == 'Yesterday') {
      final y = now.subtract(const Duration(days: 1));
      start = DateTime(y.year, y.month, y.day);
      end = DateTime(y.year, y.month, y.day);
    } else if (preset == 'This Week') {
      final monday = now.subtract(Duration(days: now.weekday - 1));
      start = DateTime(monday.year, monday.month, monday.day);
      end = DateTime(now.year, now.month, now.day);
    } else if (preset == 'This Month') {
      start = DateTime(now.year, now.month, 1);
      end = DateTime(now.year, now.month + 1, 0);
    } else if (preset == 'Previous Month') {
      start = DateTime(now.year, now.month - 1, 1);
      end = DateTime(now.year, now.month, 0);
    }

    setState(() {
      _datePreset = preset;
    });

    ref.read(transactionFilterProvider.notifier).updateFilter(
          (state) => state.copyWith(
            startDate: start,
            endDate: end,
            clearDates: preset == 'All',
          ),
        );
  }

  Future<void> _pickCustomDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (picked != null) {
      setState(() {
        _datePreset = 'Custom';
      });
      ref.read(transactionFilterProvider.notifier).updateFilter(
            (state) => state.copyWith(
              startDate: picked.start,
              endDate: picked.end,
            ),
          );
    }
  }

  void _onTypeFilterChanged(TransactionType? type) {
    ref.read(transactionFilterProvider.notifier).updateFilter(
          (state) => state.copyWith(
            types: type != null ? {type} : null,
            clearTypes: type == null,
          ),
        );
  }

  void _onSearchChanged(String query) {
    ref.read(transactionFilterProvider.notifier).updateFilter(
          (state) => state.copyWith(searchQuery: query),
        );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _datePreset = 'All';
    });
    ref.read(transactionFilterProvider.notifier).reset();
  }

  Future<void> _deleteTransaction(TransactionModel trans) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Transaction',
      message:
          'Are you sure you want to delete this ${trans.type.displayName} of ${trans.amount.format()}? If linked to a lending/borrowing record, its balance will be recalculated.',
      confirmText: 'Delete',
      isDestructive: true,
    );

    if (confirmed) {
      final repo = ref.read(transactionRepositoryProvider);
      await repo.deleteTransaction(trans.id);
      refreshFinancialData(ref);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction deleted')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = ref.watch(transactionFilterProvider);
    final transactionsAsync = ref.watch(transactionsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
        actions: [
          if (!filter.isEmpty)
            IconButton(
              icon: const Icon(Icons.filter_alt_off_rounded),
              onPressed: _resetFilters,
              tooltip: 'Reset Filters',
            ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filters Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Search note, category, or person...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                          )
                        : null,
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),

                // Date Preset Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final p in [
                        'All',
                        'Today',
                        'Yesterday',
                        'This Week',
                        'This Month',
                        'Previous Month',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(p),
                            selected: _datePreset == p,
                            onSelected: (selected) {
                              if (selected) _applyDatePreset(p);
                            },
                          ),
                        ),
                      ChoiceChip(
                        label: Text(_datePreset == 'Custom' &&
                                filter.startDate != null
                            ? '${DateFormat('d MMM').format(filter.startDate!)} - ${DateFormat('d MMM').format(filter.endDate!)}'
                            : 'Custom Range'),
                        selected: _datePreset == 'Custom',
                        onSelected: (selected) => _pickCustomDateRange(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Type Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterChip(
                        label: const Text('All Types'),
                        selected: filter.types == null || filter.types!.isEmpty,
                        onSelected: (_) => _onTypeFilterChanged(null),
                      ),
                      const SizedBox(width: 6),
                      FilterChip(
                        label: const Text('Expenses'),
                        selected:
                            filter.types?.contains(TransactionType.expense) ??
                                false,
                        onSelected: (s) => _onTypeFilterChanged(
                            s ? TransactionType.expense : null),
                      ),
                      const SizedBox(width: 6),
                      FilterChip(
                        label: const Text('Income'),
                        selected:
                            filter.types?.contains(TransactionType.income) ??
                                false,
                        onSelected: (s) => _onTypeFilterChanged(
                            s ? TransactionType.income : null),
                      ),
                      const SizedBox(width: 6),
                      FilterChip(
                        label: const Text('Lent'),
                        selected:
                            filter.types?.contains(TransactionType.moneyLent) ??
                                false,
                        onSelected: (s) => _onTypeFilterChanged(
                            s ? TransactionType.moneyLent : null),
                      ),
                      const SizedBox(width: 6),
                      FilterChip(
                        label: const Text('Borrowed'),
                        selected: filter.types
                                ?.contains(TransactionType.moneyBorrowed) ??
                            false,
                        onSelected: (s) => _onTypeFilterChanged(
                            s ? TransactionType.moneyBorrowed : null),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Transactions List with Daily Grouping
          Expanded(
            child: transactionsAsync.when(
              data: (transactions) {
                if (transactions.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.receipt_long_outlined,
                    title: 'No Transactions Found',
                    message: filter.isEmpty
                        ? 'You haven\'t recorded any transactions yet.'
                        : 'No transactions match your current search and filter criteria.',
                    actionLabel: filter.isEmpty ? null : 'Clear Filters',
                    onAction: filter.isEmpty ? null : _resetFilters,
                  );
                }

                // Group by date (yyyy-MM-dd)
                final Map<String, List<TransactionModel>> grouped = {};
                for (final t in transactions) {
                  final dateKey = DateFormat('yyyy-MM-dd').format(t.date);
                  grouped.putIfAbsent(dateKey, () => []).add(t);
                }

                final dateKeys = grouped.keys.toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: dateKeys.length,
                  itemBuilder: (context, index) {
                    final dateKey = dateKeys[index];
                    final dailyList = grouped[dateKey]!;
                    final firstDate = dailyList.first.date;
                    final formattedDate =
                        DateFormat('EEEE, d MMMM yyyy').format(firstDate);

                    // Calculate daily net impact
                    int dailyNetPaisa = 0;
                    for (final t in dailyList) {
                      dailyNetPaisa += t.cashImpact.paisa;
                    }
                    final dailyNet = Money.fromPaisa(dailyNetPaisa);
                    final isPositiveNet = dailyNetPaisa >= 0;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Daily Header
                        Padding(
                          padding: const EdgeInsets.only(top: 16, bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                formattedDate,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                              Text(
                                '${isPositiveNet ? '+' : ''}${dailyNet.format()}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isPositiveNet
                                      ? const Color(0xFF16A34A)
                                      : const Color(0xFFDC2626),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Daily Transactions
                        ...dailyList.map((trans) {
                          return TransactionTile(
                            transaction: trans,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      AddEditTransactionScreen(
                                    existingTransaction: trans,
                                  ),
                                ),
                              );
                            },
                            onEdit: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      AddEditTransactionScreen(
                                    existingTransaction: trans,
                                  ),
                                ),
                              );
                            },
                            onDelete: () => _deleteTransaction(trans),
                          );
                        }),
                      ],
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
            ),
          ),
        ],
      ),
    );
  }
}
