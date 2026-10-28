import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../data/models/debt_model.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/person_model.dart';
import '../../../data/models/person_summary.dart';
import '../../repayments/screens/record_repayment_screen.dart';
import '../../transactions/screens/add_edit_transaction_screen.dart';

class PersonDetailScreen extends ConsumerStatefulWidget {
  final String personId;

  const PersonDetailScreen({
    super.key,
    required this.personId,
  });

  @override
  ConsumerState<PersonDetailScreen> createState() => _PersonDetailScreenState();
}

class _PersonDetailScreenState extends ConsumerState<PersonDetailScreen> {
  PersonModel? _person;
  PersonFinancialSummary? _summary;
  List<DebtModel> _debts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPersonData();
  }

  Future<void> _loadPersonData() async {
    setState(() {
      _isLoading = true;
    });

    final personRepo = ref.read(personRepositoryProvider);
    final debtRepo = ref.read(debtRepositoryProvider);

    final person = await personRepo.getPersonById(widget.personId);
    final summary = await personRepo.getPersonFinancialSummary(widget.personId);
    final debts = await debtRepo.getAllDebts(personId: widget.personId);

    if (mounted) {
      setState(() {
        _person = person;
        _summary = summary;
        _debts = debts;
        _isLoading = false;
      });
    }
  }

  Future<void> _editPerson() async {
    if (_person == null) return;

    final nameController = TextEditingController(text: _person!.name);
    final phoneController =
        TextEditingController(text: _person!.phoneNumber ?? '');
    final noteController = TextEditingController(text: _person!.note ?? '');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Name *'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: 'Phone Number'),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(labelText: 'Note'),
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
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true && nameController.text.trim().isNotEmpty) {
      final updated = _person!.copyWith(
        name: nameController.text.trim(),
        phoneNumber: phoneController.text.trim().isNotEmpty
            ? phoneController.text.trim()
            : null,
        note: noteController.text.trim().isNotEmpty
            ? noteController.text.trim()
            : null,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      );

      final personRepo = ref.read(personRepositoryProvider);
      await personRepo.updatePerson(updated);
      refreshFinancialData(ref);
      await _loadPersonData();
    }
  }

  Future<void> _deletePerson() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Contact',
      message:
          'Are you sure you want to delete ${_person?.name}? This will also delete all associated debts and transactions.',
      confirmText: 'Delete',
      isDestructive: true,
    );

    if (confirmed) {
      final personRepo = ref.read(personRepositoryProvider);
      await personRepo.deletePerson(widget.personId);
      refreshFinancialData(ref);
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  void _addLendTransaction() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => const AddEditTransactionScreen(
              initialType: TransactionType.moneyLent,
            ),
          ),
        )
        .then((_) => _loadPersonData());
  }

  void _addBorrowTransaction() {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (context) => const AddEditTransactionScreen(
              initialType: TransactionType.moneyBorrowed,
            ),
          ),
        )
        .then((_) => _loadPersonData());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_person == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Contact not found')),
      );
    }

    final summary = _summary ??
        PersonFinancialSummary(
          personId: _person!.id,
          personName: _person!.name,
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(_person!.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: _editPerson,
            tooltip: 'Edit Contact',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: _deletePerson,
            tooltip: 'Delete Contact',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Contact Info Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor:
                            theme.colorScheme.primary.withValues(alpha: 0.15),
                        child: Text(
                          _person!.name.isNotEmpty ? _person!.name[0].toUpperCase() : '?',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _person!.name,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (_person!.phoneNumber != null) ...[
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.phone_rounded,
                                      size: 14, color: Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(
                                    _person!.phoneNumber!,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (_person!.note != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                _person!.note!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.55),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Ledger Overview Cards (Section 10 requirement: separate receivables & payables)
          Row(
            children: [
              Expanded(
                child: Card(
                  color: AppColors.lendPurple.withValues(alpha: isDark ? 0.2 : 0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'To Receive',
                          style: TextStyle(
                            color: AppColors.lendPurple,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            summary.currentReceivable.format(),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.lendPurple,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Lent: ${summary.totalLent.format()}\nRecv: ${summary.totalRepaidReceived.format()}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Card(
                  color: AppColors.borrowAmber.withValues(alpha: isDark ? 0.2 : 0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'To Pay',
                          style: TextStyle(
                            color: AppColors.borrowAmber,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          alignment: Alignment.centerLeft,
                          fit: BoxFit.scaleDown,
                          child: Text(
                            summary.currentPayable.format(),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.borrowAmber,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Borrowed: ${summary.totalBorrowed.format()}\nPaid: ${summary.totalRepaidPaid.format()}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _addLendTransaction,
                  icon: const Icon(Icons.arrow_outward_rounded, size: 16),
                  label: const Text('Lend Money'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.lendPurple,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _addBorrowTransaction,
                  icon: const Icon(Icons.call_received_rounded, size: 16),
                  label: const Text('Borrow Money'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.borrowAmber,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Debts / Loans Ledger List
          Text(
            'Ledger Records',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),

          if (_debts.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  'No lending or borrowing records with ${_person!.name}.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
            ),
          ] else ...[
            ..._debts.map((debt) {
              final isLend = debt.type == DebtType.lend;
              final accentColor = isLend ? AppColors.lendPurple : AppColors.borrowAmber;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isLend ? Icons.arrow_outward_rounded : Icons.call_received_rounded,
                                color: accentColor,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isLend ? 'Money Lent' : 'Money Borrowed',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: accentColor,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: debt.isSettled
                                  ? const Color(0xFF16A34A).withValues(alpha: 0.15)
                                  : accentColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              debt.isSettled ? 'Settled' : 'Active',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: debt.isSettled ? const Color(0xFF16A34A) : accentColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Principal: ${debt.amount.format()}'),
                          Text(
                            'Outstanding: ${debt.outstandingAmount.format()}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: debt.repaymentProgress,
                        backgroundColor: Colors.grey.withValues(alpha: 0.2),
                        color: debt.isSettled ? const Color(0xFF16A34A) : accentColor,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Repaid: ${debt.repaidAmount.format()} (${(debt.repaymentProgress * 100).toStringAsFixed(0)}%)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                      if (debt.note != null && debt.note!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Note: ${debt.note!}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                      if (!debt.isSettled) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            icon: const Icon(Icons.payment_rounded, size: 16),
                            label: Text(isLend ? 'Record Repayment Recv' : 'Record Repayment Paid'),
                            onPressed: () {
                              Navigator.of(context)
                                  .push(
                                    MaterialPageRoute(
                                      builder: (context) => RecordRepaymentScreen(debt: debt),
                                    ),
                                  )
                                  .then((_) => _loadPersonData());
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
