import 'package:flutter/material.dart';
import '../../../core/widgets/icon_helper.dart';
import '../../../data/models/enums.dart';
import '../../../data/models/transaction_model.dart';

class TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final isIncomeFlow = transaction.type == TransactionType.income ||
        transaction.type == TransactionType.moneyBorrowed ||
        transaction.type == TransactionType.lendingRepayment;

    final flowColor = isIncomeFlow ? const Color(0xFF10B981) : const Color(0xFFEF4444);
    final flowPrefix = isIncomeFlow ? '+' : '-';

    IconData iconData;
    Color iconColor;

    if (transaction.type == TransactionType.income ||
        transaction.type == TransactionType.expense) {
      iconData = IconHelper.getIcon(transaction.categoryIcon);
      iconColor = IconHelper.parseColor(transaction.categoryColor);
    } else if (transaction.type == TransactionType.moneyLent) {
      iconData = Icons.arrow_outward_rounded;
      iconColor = const Color(0xFF8B5CF6);
    } else if (transaction.type == TransactionType.moneyBorrowed) {
      iconData = Icons.call_received_rounded;
      iconColor = const Color(0xFFF59E0B);
    } else if (transaction.type == TransactionType.lendingRepayment) {
      iconData = Icons.check_circle_outline_rounded;
      iconColor = const Color(0xFF10B981);
    } else {
      iconData = Icons.payment_rounded;
      iconColor = const Color(0xFF0EA5E9);
    }

    String primaryTitle;
    if (transaction.type.isDebtRelated && transaction.personName != null) {
      primaryTitle = '${transaction.personName} (${transaction.type.shortName})';
    } else {
      primaryTitle = transaction.categoryName ?? transaction.type.displayName;
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 0),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: isDark ? 0.2 : 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(iconData, color: iconColor, size: 22),
        ),
        title: Text(
          primaryTitle,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (transaction.note != null && transaction.note!.isNotEmpty) ...[
              Text(
                transaction.note!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            Text(
              '${transaction.date.year}-${transaction.date.month.toString().padLeft(2, '0')}-${transaction.date.day.toString().padLeft(2, '0')}${transaction.time != null ? ' • ${transaction.time}' : ''}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                fontSize: 11,
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$flowPrefix${transaction.amount.format()}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: flowColor,
                letterSpacing: -0.3,
              ),
            ),
            if (onDelete != null || onEdit != null) ...[
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(
                  Icons.more_vert_rounded,
                  size: 20,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
                onSelected: (val) {
                  if (val == 'edit' && onEdit != null) onEdit!();
                  if (val == 'delete' && onDelete != null) onDelete!();
                },
                itemBuilder: (context) => [
                  if (onEdit != null)
                    const PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
                          SizedBox(width: 8),
                          Text('Edit'),
                        ],
                      ),
                    ),
                  if (onDelete != null)
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline_rounded,
                              size: 18, color: theme.colorScheme.error),
                          const SizedBox(width: 8),
                          Text('Delete',
                              style: TextStyle(color: theme.colorScheme.error)),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
