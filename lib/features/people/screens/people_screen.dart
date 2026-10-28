import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../data/models/person_model.dart';
import '../../../data/models/person_summary.dart';
import 'person_detail_screen.dart';

class PeopleScreen extends ConsumerStatefulWidget {
  const PeopleScreen({super.key});

  @override
  ConsumerState<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends ConsumerState<PeopleScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _addPerson() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final noteController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Full Name *'),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(
                labelText: 'Phone Number (Optional)',
                hintText: 'e.g. 01712345678',
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Note (Optional)',
                hintText: 'e.g. Friend, Colleague',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.trim().isNotEmpty) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (result == true && nameController.text.trim().isNotEmpty) {
      final now = DateTime.now().millisecondsSinceEpoch;
      final newPerson = PersonModel(
        id: const Uuid().v4(),
        name: nameController.text.trim(),
        phoneNumber: phoneController.text.trim().isNotEmpty
            ? phoneController.text.trim()
            : null,
        note: noteController.text.trim().isNotEmpty
            ? noteController.text.trim()
            : null,
        createdAt: now,
        updatedAt: now,
      );

      final repo = ref.read(personRepositoryProvider);
      await repo.insertPerson(newPerson);
      refreshFinancialData(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final summariesAsync = ref.watch(peopleSummariesProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('People & Ledger'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'All Contacts'),
            Tab(text: 'To Receive'),
            Tab(text: 'To Pay'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Total Ledger Summary Card
          summaryAsync.when(
            data: (summary) {
              return Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.lendPurple
                              .withValues(alpha: isDark ? 0.2 : 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.lendPurple
                                .withValues(alpha: isDark ? 0.3 : 0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total to Receive',
                              style: TextStyle(
                                color: AppColors.lendPurple,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                summary.moneyToReceive.format(),
                                style: TextStyle(
                                  color: AppColors.lendPurple,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.borrowAmber
                              .withValues(alpha: isDark ? 0.2 : 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.borrowAmber
                                .withValues(alpha: isDark ? 0.3 : 0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total to Pay',
                              style: TextStyle(
                                color: AppColors.borrowAmber,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                summary.moneyToPay.format(),
                                style: TextStyle(
                                  color: AppColors.borrowAmber,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
          ),

          // Search Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.trim().toLowerCase();
                });
              },
              decoration: const InputDecoration(
                hintText: 'Search contact by name...',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Tab Views
          Expanded(
            child: summariesAsync.when(
              data: (summaries) {
                // Apply Search
                final filtered = summaries.where((s) {
                  if (_searchQuery.isEmpty) return true;
                  return s.personName.toLowerCase().contains(_searchQuery);
                }).toList();

                return TabBarView(
                  controller: _tabController,
                  children: [
                    // All Contacts Tab
                    _buildList(filtered, 'all'),
                    // To Receive Tab
                    _buildList(
                      filtered.where((s) => !s.currentReceivable.isZero).toList(),
                      'receive',
                    ),
                    // To Pay Tab
                    _buildList(
                      filtered.where((s) => !s.currentPayable.isZero).toList(),
                      'pay',
                    ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error loading contacts: $err')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addPerson,
        icon: const Icon(Icons.person_add_rounded),
        label: const Text('Add Contact'),
      ),
    );
  }

  Widget _buildList(List<PersonFinancialSummary> list, String filterType) {
    if (list.isEmpty) {
      String title = 'No Contacts';
      String msg = 'Add people to track lending, borrowing, and repayments.';
      if (filterType == 'receive') {
        title = 'No Receivables';
        msg = 'Nobody currently owes you money.';
      } else if (filterType == 'pay') {
        title = 'No Payables';
        msg = 'You currently have no outstanding debts to pay.';
      }

      return EmptyStateView(
        icon: Icons.people_outline_rounded,
        title: title,
        message: msg,
        actionLabel: filterType == 'all' ? 'Add Contact' : null,
        onAction: filterType == 'all' ? _addPerson : null,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final summary = list[index];

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4),
          child: ListTile(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) =>
                      PersonDetailScreen(personId: summary.personId),
                ),
              );
            },
            leading: CircleAvatar(
              backgroundColor:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
              child: Text(
                summary.personName.isNotEmpty
                    ? summary.personName[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            title: Text(
              summary.personName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Row(
              children: [
                if (!summary.currentReceivable.isZero) ...[
                  Text(
                    'To Receive: ${summary.currentReceivable.format()}',
                    style: const TextStyle(
                      color: AppColors.lendPurple,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (!summary.currentPayable.isZero) ...[
                  Text(
                    'To Pay: ${summary.currentPayable.format()}',
                    style: const TextStyle(
                      color: AppColors.borrowAmber,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (summary.currentReceivable.isZero &&
                    summary.currentPayable.isZero) ...[
                  const Text(
                    'Settled',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ],
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
        );
      },
    );
  }
}
