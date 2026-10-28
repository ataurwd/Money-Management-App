import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../app/providers.dart';
import '../../../core/models/money.dart';
import '../../../core/widgets/icon_helper.dart';
import '../../../data/models/debt_model.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/person_model.dart';
import '../../../data/models/transaction_model.dart';

class AddEditTransactionScreen extends ConsumerStatefulWidget {
  final TransactionModel? existingTransaction;
  final TransactionType? initialType;

  const AddEditTransactionScreen({
    super.key,
    this.existingTransaction,
    this.initialType,
  });

  @override
  ConsumerState<AddEditTransactionScreen> createState() =>
      _AddEditTransactionScreenState();
}

class _AddEditTransactionScreenState
    extends ConsumerState<AddEditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late TransactionType _selectedType;
  late DateTime _selectedDate;
  TimeOfDay? _selectedTime;
  String? _selectedCategoryId;
  String? _selectedPersonId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingTransaction;
    if (existing != null) {
      _selectedType = existing.type;
      _selectedDate = existing.date;
      _amountController.text = (existing.amount.paisa / 100.0).toStringAsFixed(2);
      _noteController.text = existing.note ?? '';
      _selectedCategoryId = existing.categoryId;
      _selectedPersonId = existing.personId;
      if (existing.time != null && existing.time!.contains(':')) {
        final parts = existing.time!.split(':');
        _selectedTime = TimeOfDay(
          hour: int.tryParse(parts[0]) ?? 12,
          minute: int.tryParse(parts[1]) ?? 0,
        );
      }
    } else {
      _selectedType = widget.initialType ?? TransactionType.expense;
      _selectedDate = DateTime.now();
      _selectedTime = TimeOfDay.now();
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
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

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _quickAddPerson() async {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Contact'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Person Name *',
                hintText: 'e.g. Rahim Ahmed',
              ),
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
        createdAt: now,
        updatedAt: now,
      );

      final personRepo = ref.read(personRepositoryProvider);
      await personRepo.insertPerson(newPerson);
      ref.invalidate(peopleSummariesProvider);

      setState(() {
        _selectedPersonId = newPerson.id;
      });
    }
  }

  Future<void> _saveTransaction() async {
    if (_isSaving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final amountDouble = double.tryParse(_amountController.text.trim());
    if (amountDouble == null || amountDouble <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an amount greater than 0')),
      );
      return;
    }

    final isDebtType = _selectedType == TransactionType.moneyLent ||
        _selectedType == TransactionType.moneyBorrowed;

    if (isDebtType && _selectedPersonId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select or add a person for lending/borrowing')),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final amount = Money.fromTaka(amountDouble);
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final timeStr = _selectedTime != null
          ? '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}'
          : null;

      if (isDebtType) {
        // Lending or Borrowing
        final debtType = _selectedType == TransactionType.moneyLent
            ? DebtType.lend
            : DebtType.borrow;

        final debtId = widget.existingTransaction?.debtId ?? const Uuid().v4();
        final debt = DebtModel(
          id: debtId,
          personId: _selectedPersonId!,
          type: debtType,
          amount: amount,
          repaidAmount: Money.zero,
          date: _selectedDate,
          note: _noteController.text.trim().isNotEmpty
              ? _noteController.text.trim()
              : null,
          createdAt: widget.existingTransaction?.createdAt ?? nowMs,
          updatedAt: nowMs,
        );

        final debtRepo = ref.read(debtRepositoryProvider);
        if (widget.existingTransaction != null) {
          await debtRepo.updateDebt(debt);
        } else {
          await debtRepo.insertDebt(debt, createInitialTransaction: true);
        }
      } else {
        // Standard Income or Expense
        final transId = widget.existingTransaction?.id ?? const Uuid().v4();
        final transaction = TransactionModel(
          id: transId,
          type: _selectedType,
          amount: amount,
          date: _selectedDate,
          time: timeStr,
          categoryId: _selectedCategoryId,
          personId: _selectedPersonId,
          note: _noteController.text.trim().isNotEmpty
              ? _noteController.text.trim()
              : null,
          createdAt: widget.existingTransaction?.createdAt ?? nowMs,
          updatedAt: nowMs,
        );

        final transRepo = ref.read(transactionRepositoryProvider);
        if (widget.existingTransaction != null) {
          await transRepo.updateTransaction(transaction);
        } else {
          await transRepo.insertTransaction(transaction);
        }
      }

      refreshFinancialData(ref);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.existingTransaction != null
                  ? 'Transaction updated successfully!'
                  : 'Transaction saved successfully!',
            ),
            backgroundColor: const Color(0xFF16A34A),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving transaction: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Color _getTypeColor(TransactionType type, bool isDark) {
    switch (type) {
      case TransactionType.expense:
        return isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
      case TransactionType.income:
        return isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A);
      case TransactionType.moneyLent:
        return isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);
      case TransactionType.moneyBorrowed:
        return isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
      default:
        return const Color(0xFF2563EB);
    }
  }

  Widget _buildTypeCard({
    required TransactionType type,
    required String label,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: isDark ? 0.20 : 0.08)
                : (isDark ? const Color(0xFF1F2937) : Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? color
                  : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
              width: isSelected ? 2.0 : 1.0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.18),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: isSelected
                      ? color
                      : color.withValues(alpha: isDark ? 0.25 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : color,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        color: isSelected
                            ? (isDark ? Colors.white : color)
                            : (isDark ? Colors.white : const Color(0xFF0F172A)),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                        color: isSelected
                            ? color
                            : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle_rounded,
                  color: color,
                  size: 16,
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.existingTransaction != null;

    final categoriesAsync = ref.watch(
      categoriesProvider(
        _selectedType == TransactionType.income ? 'income' : 'expense',
      ),
    );
    final peopleAsync = ref.watch(peopleSummariesProvider);

    final isDebtType = _selectedType == TransactionType.moneyLent ||
        _selectedType == TransactionType.moneyBorrowed;
    final isDark = theme.brightness == Brightness.dark;
    final activeColor = _getTypeColor(_selectedType, isDark);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Transaction' : 'New Transaction'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              children: [
                // Section Title: Transaction Type
                Row(
                  children: [
                    Text(
                      'Transaction Type',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: activeColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _selectedType.displayName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: activeColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // 2x2 Type Selection Grid - No Cramping or Text Wrapping
                Row(
                  children: [
                    Expanded(
                      child: _buildTypeCard(
                        type: TransactionType.expense,
                        label: 'Expense',
                        subtitle: 'Cash Outflow',
                        icon: Icons.arrow_upward_rounded,
                        color: isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626),
                        isSelected: _selectedType == TransactionType.expense,
                        isDark: isDark,
                        onTap: () {
                          setState(() {
                            _selectedType = TransactionType.expense;
                            _selectedCategoryId = null;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildTypeCard(
                        type: TransactionType.income,
                        label: 'Income',
                        subtitle: 'Cash Inflow',
                        icon: Icons.arrow_downward_rounded,
                        color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A),
                        isSelected: _selectedType == TransactionType.income,
                        isDark: isDark,
                        onTap: () {
                          setState(() {
                            _selectedType = TransactionType.income;
                            _selectedCategoryId = null;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _buildTypeCard(
                        type: TransactionType.moneyLent,
                        label: 'Lend Money',
                        subtitle: 'To Receive',
                        icon: Icons.call_made_rounded,
                        color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB),
                        isSelected: _selectedType == TransactionType.moneyLent,
                        isDark: isDark,
                        onTap: () {
                          setState(() {
                            _selectedType = TransactionType.moneyLent;
                            _selectedCategoryId = null;
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildTypeCard(
                        type: TransactionType.moneyBorrowed,
                        label: 'Borrow Money',
                        subtitle: 'To Repay',
                        icon: Icons.call_received_rounded,
                        color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706),
                        isSelected: _selectedType == TransactionType.moneyBorrowed,
                        isDark: isDark,
                        onTap: () {
                          setState(() {
                            _selectedType = TransactionType.moneyBorrowed;
                            _selectedCategoryId = null;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Hero Amount Input Field Card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: activeColor.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'AMOUNT *',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                          ),
                          Text(
                            'BDT (৳)',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: activeColor,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            '৳',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: activeColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextFormField(
                              controller: _amountController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              autofocus: !isEditing,
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                              decoration: InputDecoration(
                                hintText: '0.00',
                                hintStyle: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w700,
                                  color: (isDark ? Colors.white : Colors.black)
                                      .withValues(alpha: 0.22),
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                                isDense: true,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please enter an amount';
                                }
                                final val = double.tryParse(value.trim());
                                if (val == null || val <= 0) {
                                  return 'Amount must be greater than zero';
                                }
                                return null;
                              },
                            ),
                          ),
                          if (_amountController.text.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.cancel_rounded, size: 20),
                              onPressed: () {
                                setState(() {
                                  _amountController.clear();
                                });
                              },
                              color: isDark ? Colors.white38 : Colors.black38,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Date & Time Cards Row
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _selectDate,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1F2937) : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.calendar_today_rounded,
                                  size: 16,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Date *',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                    Text(
                                      DateFormat('dd MMM, yyyy').format(_selectedDate),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: _selectTime,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1F2937) : Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.secondary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                  color: theme.colorScheme.secondary,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Time',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                    Text(
                                      _selectedTime != null
                                          ? _selectedTime!.format(context)
                                          : 'Select Time',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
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

                // Category Selection (For Income & Expense)
                if (!isDebtType) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Category',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _selectedCategoryId == null ? 'Optional' : 'Selected',
                        style: TextStyle(
                          fontSize: 11,
                          color: _selectedCategoryId != null
                              ? activeColor
                              : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  categoriesAsync.when(
                    data: (categories) {
                      if (categories.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'No categories found.',
                            style: TextStyle(
                              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                            ),
                          ),
                        );
                      }
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: categories.map((cat) {
                          final isSelected = _selectedCategoryId == cat.id;
                          final color = IconHelper.parseColor(cat.colorHex);
                          return ChoiceChip(
                            label: Text(
                              cat.name,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark ? Colors.white : const Color(0xFF1E293B)),
                              ),
                            ),
                            avatar: Icon(
                              IconHelper.getIcon(cat.iconName),
                              size: 16,
                              color: isSelected ? Colors.white : color,
                            ),
                            selected: isSelected,
                            selectedColor: color,
                            backgroundColor: color.withValues(alpha: isDark ? 0.16 : 0.08),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: isSelected ? color : color.withValues(alpha: 0.25),
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            onSelected: (selected) {
                              setState(() {
                                _selectedCategoryId = selected ? cat.id : null;
                              });
                            },
                          );
                        }).toList(),
                      );
                    },
                    loading: () => const LinearProgressIndicator(),
                    error: (err, _) => Text('Failed to load categories: $err'),
                  ),
                  const SizedBox(height: 20),
                ],

                // Person Selection (For Lending & Borrowing)
                if (isDebtType) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _selectedType == TransactionType.moneyLent
                            ? 'Lending to Person *'
                            : 'Borrowing from Person *',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _quickAddPerson,
                        icon: const Icon(Icons.person_add_rounded, size: 16),
                        label: const Text('Add Contact', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  peopleAsync.when(
                    data: (summaries) {
                      if (summaries.isEmpty) {
                        return OutlinedButton.icon(
                          onPressed: _quickAddPerson,
                          icon: const Icon(Icons.person_add_rounded),
                          label: const Text('No contacts yet. Tap to add contact.'),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      }
                      return DropdownButtonFormField<String>(
                        initialValue: _selectedPersonId,
                        decoration: InputDecoration(
                          hintText: 'Select contact',
                          prefixIcon: Icon(Icons.person_outline_rounded, color: activeColor),
                          filled: true,
                          fillColor: isDark ? const Color(0xFF1F2937) : Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                            ),
                          ),
                        ),
                        items: summaries.map((s) {
                          return DropdownMenuItem(
                            value: s.personId,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: activeColor.withValues(alpha: 0.15),
                                  child: Text(
                                    s.personName.isNotEmpty ? s.personName[0].toUpperCase() : '?',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: activeColor,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(s.personName, style: const TextStyle(fontWeight: FontWeight.w600)),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedPersonId = val;
                          });
                        },
                      );
                    },
                    loading: () => const LinearProgressIndicator(),
                    error: (err, _) => Text('Error loading contacts: $err'),
                  ),
                  const SizedBox(height: 20),
                ],

                // Note / Description Field
                Text(
                  'Note / Description',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'e.g. Lunch with team, monthly groceries, bKash transfer note...',
                    filled: true,
                    fillColor: isDark ? const Color(0xFF1F2937) : Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: activeColor,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Save & Cancel Action Buttons
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: BorderSide(
                            color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveTransaction,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_rounded, size: 20),
                        label: Text(
                          isEditing
                              ? 'Update'
                              : _selectedType == TransactionType.expense
                                  ? 'Save Expense'
                                  : _selectedType == TransactionType.income
                                      ? 'Save Income'
                                      : _selectedType == TransactionType.moneyLent
                                          ? 'Record Lending'
                                          : 'Record Borrowing',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: activeColor,
                          foregroundColor: Colors.white,
                          elevation: 2,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
