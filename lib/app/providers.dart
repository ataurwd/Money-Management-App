import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models/money.dart';
import '../data/database/app_database.dart';
import '../data/models/category_model.dart';
import '../data/models/debt_model.dart';
import '../data/models/enums.dart';
import '../data/models/person_summary.dart';
import '../data/models/summary_model.dart';
import '../data/models/transaction_filter.dart';
import '../data/models/transaction_model.dart';
import '../data/repositories/category_repository.dart';
import '../data/repositories/debt_repository.dart';
import '../data/repositories/person_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/transaction_repository.dart';
import '../data/services/demo_data_service.dart';
import '../features/backup/backup_service.dart';

// Foundation Providers (Overridden in main)
final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('databaseProvider must be overridden');
});

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

// Repositories
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SettingsRepository(prefs);
});

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return CategoryRepository(db);
});

final personRepositoryProvider = Provider<PersonRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return PersonRepository(db);
});

final debtRepositoryProvider = Provider<DebtRepository>((ref) {
  final db = ref.watch(databaseProvider);
  return DebtRepository(db);
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  final db = ref.watch(databaseProvider);
  final debtRepo = ref.watch(debtRepositoryProvider);
  return TransactionRepository(db, debtRepo);
});

final backupServiceProvider = Provider<BackupService>((ref) {
  final db = ref.watch(databaseProvider);
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  return BackupService(db, settingsRepo);
});

final demoDataServiceProvider = Provider<DemoDataService>((ref) {
  final db = ref.watch(databaseProvider);
  final transRepo = ref.watch(transactionRepositoryProvider);
  final debtRepo = ref.watch(debtRepositoryProvider);
  final personRepo = ref.watch(personRepositoryProvider);
  final catRepo = ref.watch(categoryRepositoryProvider);
  final settingsRepo = ref.watch(settingsRepositoryProvider);
  return DemoDataService(db, transRepo, debtRepo, personRepo, catRepo, settingsRepo);
});

// Theme Controller using Riverpod 3 Notifier
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final settings = ref.watch(settingsRepositoryProvider);
    return settings.getThemeMode();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref.read(settingsRepositoryProvider).setThemeMode(mode);
  }

  void toggleTheme() {
    if (state == ThemeMode.dark) {
      setThemeMode(ThemeMode.light);
    } else {
      setThemeMode(ThemeMode.dark);
    }
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

// Opening Balance Controller
class OpeningBalanceNotifier extends Notifier<Money> {
  @override
  Money build() {
    final settings = ref.watch(settingsRepositoryProvider);
    return settings.getOpeningBalance();
  }

  Future<void> setBalance(Money balance) async {
    state = balance;
    await ref.read(settingsRepositoryProvider).setOpeningBalance(balance);
    ref.invalidate(dashboardSummaryProvider);
  }
}

final openingBalanceProvider =
    NotifierProvider<OpeningBalanceNotifier, Money>(OpeningBalanceNotifier.new);

// Dashboard Summary Provider
final dashboardSummaryProvider = FutureProvider<DashboardSummary>((ref) async {
  final transRepo = ref.watch(transactionRepositoryProvider);
  final openingBalance = ref.watch(openingBalanceProvider);
  return transRepo.getDashboardSummary(openingBalance: openingBalance);
});

// Recent Transactions Provider
final recentTransactionsProvider =
    FutureProvider<List<TransactionModel>>((ref) async {
  final transRepo = ref.watch(transactionRepositoryProvider);
  return transRepo.getTransactions(limit: 6);
});

// Transaction Filter Controller
class TransactionFilterNotifier extends Notifier<TransactionFilter> {
  @override
  TransactionFilter build() => const TransactionFilter();

  void updateFilter(TransactionFilter Function(TransactionFilter) update) {
    state = update(state);
  }

  void setFilter(TransactionFilter filter) {
    state = filter;
  }

  void reset() {
    state = const TransactionFilter();
  }
}

final transactionFilterProvider =
    NotifierProvider<TransactionFilterNotifier, TransactionFilter>(
  TransactionFilterNotifier.new,
);

final transactionsListProvider =
    FutureProvider<List<TransactionModel>>((ref) async {
  final transRepo = ref.watch(transactionRepositoryProvider);
  final filter = ref.watch(transactionFilterProvider);
  return transRepo.getTransactions(filter: filter);
});

// Categories Providers
final categoriesProvider =
    FutureProvider.family<List<CategoryModel>, String?>((ref, type) async {
  final catRepo = ref.watch(categoryRepositoryProvider);
  return catRepo.getCategories(type: type);
});

// People & Ledger Providers
final peopleSummariesProvider =
    FutureProvider<List<PersonFinancialSummary>>((ref) async {
  final personRepo = ref.watch(personRepositoryProvider);
  return personRepo.getAllPeopleFinancialSummaries();
});

final debtsProvider =
    FutureProvider.family<List<DebtModel>, ({DebtType? type, bool? isSettled, String? personId})>(
        (ref, params) async {
  final debtRepo = ref.watch(debtRepositoryProvider);
  return debtRepo.getAllDebts(
    type: params.type,
    isSettled: params.isSettled,
    personId: params.personId,
  );
});

// Refresh helper to invalidate all financial state after mutations
void refreshFinancialData(WidgetRef ref) {
  ref.invalidate(dashboardSummaryProvider);
  ref.invalidate(recentTransactionsProvider);
  ref.invalidate(transactionsListProvider);
  ref.invalidate(peopleSummariesProvider);
  ref.invalidate(debtsProvider);
}
