import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/models/money.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../backup/backup_file_helper.dart';
import '../../calendar/screens/calendar_screen.dart';
import 'categories_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _changeOpeningBalance(BuildContext context, WidgetRef ref) async {
    final current = ref.read(openingBalanceProvider);
    final controller = TextEditingController(
      text: (current.paisa / 100.0).toStringAsFixed(2),
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Configure Opening Balance'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Set your starting cash or bank balance before recorded income and expenses.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                prefixText: '৳ ',
                labelText: 'Opening Balance *',
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == true) {
      final value = double.tryParse(controller.text.trim()) ?? 0.0;
      await ref
          .read(openingBalanceProvider.notifier)
          .setBalance(Money.fromTaka(value));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Opening balance updated!')),
        );
      }
    }
  }

  Future<void> _exportJsonBackup(BuildContext context, WidgetRef ref) async {
    try {
      final backupService = ref.read(backupServiceProvider);
      final json = await backupService.exportJsonBackup();
      final nowStr = DateTime.now().toIso8601String().split('T').first;
      await BackupFileHelper.exportFile(
        content: json,
        fileName: 'hisab_backup_$nowStr.json',
        mimeType: 'application/json',
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup ready to save or share!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export backup: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _importJsonBackup(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Import Backup File',
      message:
          'Restoring a backup will replace your current transactions, contacts, and debts with the backup file data. Are you sure you want to proceed?',
      confirmText: 'Select File',
      isDestructive: true,
    );

    if (!confirmed) return;

    try {
      final jsonString = await BackupFileHelper.pickJsonBackupFile();
      if (jsonString == null) return;

      final backupService = ref.read(backupServiceProvider);
      final result = await backupService.restoreJsonBackup(jsonString);

      if (context.mounted) {
        if (result.success) {
          refreshFinancialData(ref);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${result.message} (${result.importedTransactions} transactions, ${result.importedPeople} contacts restored)',
              ),
              backgroundColor: const Color(0xFF16A34A),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(result.message),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Import error: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _exportCsvTransactions(BuildContext context, WidgetRef ref) async {
    try {
      final backupService = ref.read(backupServiceProvider);
      final csv = await backupService.exportTransactionsCsv();
      final nowStr = DateTime.now().toIso8601String().split('T').first;
      await BackupFileHelper.exportFile(
        content: csv,
        fileName: 'hisab_transactions_$nowStr.csv',
        mimeType: 'text/csv',
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CSV ready to save or share!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to export CSV: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    }
  }

  Future<void> _loadSampleData(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Load Demo Data',
      message:
          'This will populate sample financial data (income, expenses, Rahim lend & Karim borrow examples) for testing. Existing data will be reset.',
      confirmText: 'Load Demo',
    );

    if (confirmed) {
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
    }
  }

  Future<void> _clearAllData(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Erase All Financial Data?',
      message:
          'DANGER: This action is irreversible. All your transactions, debts, contacts, and custom categories will be permanently deleted from this device.',
      confirmText: 'Erase Everything',
      isDestructive: true,
    );

    if (confirmed) {
      final db = ref.read(databaseProvider);
      await db.clearAllData();
      await ref.read(openingBalanceProvider.notifier).setBalance(Money.zero);
      refreshFinancialData(ref);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('All local financial records erased.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final openingBalance = ref.watch(openingBalanceProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          // Appearance Section
          _buildSectionHeader(theme, 'Appearance & Theme'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.brightness_auto_rounded),
                  title: const Text('System Default'),
                  subtitle: const Text('Follow device system theme'),
                  trailing: themeMode == ThemeMode.system
                      ? Icon(Icons.check_circle_rounded,
                          color: theme.colorScheme.primary)
                      : const Icon(Icons.circle_outlined, color: Colors.grey),
                  onTap: () => ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(ThemeMode.system),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.light_mode_rounded),
                  title: const Text('Light Mode'),
                  trailing: themeMode == ThemeMode.light
                      ? Icon(Icons.check_circle_rounded,
                          color: theme.colorScheme.primary)
                      : const Icon(Icons.circle_outlined, color: Colors.grey),
                  onTap: () => ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(ThemeMode.light),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.dark_mode_rounded),
                  title: const Text('Dark Mode'),
                  trailing: themeMode == ThemeMode.dark
                      ? Icon(Icons.check_circle_rounded,
                          color: theme.colorScheme.primary)
                      : const Icon(Icons.circle_outlined, color: Colors.grey),
                  onTap: () => ref
                      .read(themeModeProvider.notifier)
                      .setThemeMode(ThemeMode.dark),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Financial Preferences Section
          _buildSectionHeader(theme, 'Financial Preferences'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Opening Balance'),
                  subtitle: Text('Starting Cash: ${openingBalance.format()}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _changeOpeningBalance(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.currency_exchange_rounded),
                  title: const Text('Default Currency'),
                  subtitle: const Text('Bangladeshi Taka (BDT - ৳)'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '৳ BDT',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: const Text('Manage Categories'),
                  subtitle: const Text('Customize income and expense tags'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CategoriesScreen()),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: const Text('Calendar View'),
                  subtitle: const Text('View and navigate transactions by date'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CalendarScreen()),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Backup & Data Export Section
          _buildSectionHeader(theme, 'Backup & Restore'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.file_download_outlined),
                  title: const Text('Export JSON Backup'),
                  subtitle: const Text('Save full offline backup of all data'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _exportJsonBackup(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.file_upload_outlined),
                  title: const Text('Import JSON Backup'),
                  subtitle: const Text('Restore records from a backup file'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _importJsonBackup(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.table_chart_outlined),
                  title: const Text('Export Transactions to CSV'),
                  subtitle: const Text('Compatible with Excel and Google Sheets'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _exportCsvTransactions(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Data Management & Danger Zone
          _buildSectionHeader(theme, 'Data Management'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.dataset_outlined),
                  title: const Text('Load Sample Demo Data'),
                  subtitle: const Text('Populate demo transactions for testing'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _loadSampleData(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_rounded,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    'Clear All Financial Records',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  subtitle: const Text('Permanently erase all local data'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _clearAllData(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Privacy Card
          Card(
            color: AppColors.lightSecondary.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.security_rounded,
                    color: AppColors.lightSecondary,
                    size: 28,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Privacy-First Architecture',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.lightSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'No account. No tracking. No remote servers. All your financial data stays securely on your device.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.75),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // About App Branding
          Center(
            child: Column(
              children: [
                Text(
                  'Hisab',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Every Taka, Accounted For.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Version 1.0.0 • Offline Personal Finance',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(ThemeData theme, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
