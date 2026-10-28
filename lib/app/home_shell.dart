import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/widgets/adaptive_scaffold.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/people/screens/people_screen.dart';
import '../features/reports/screens/reports_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import '../features/transactions/screens/history_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _currentIndex = 0;

  void _onDestinationSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        onNavigateToHistory: () => _onDestinationSelected(1),
        onNavigateToPeople: () => _onDestinationSelected(2),
        onNavigateToSettings: () => _onDestinationSelected(4),
      ),
      const HistoryScreen(),
      const PeopleScreen(),
      const ReportsScreen(),
      const SettingsScreen(),
    ];

    return AdaptiveScaffold(
      selectedIndex: _currentIndex,
      onDestinationSelected: _onDestinationSelected,
      destinations: const [
        AdaptiveScaffoldDestination(
          label: 'Home',
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard_rounded,
        ),
        AdaptiveScaffoldDestination(
          label: 'Transactions',
          icon: Icons.receipt_long_outlined,
          selectedIcon: Icons.receipt_long_rounded,
        ),
        AdaptiveScaffoldDestination(
          label: 'People',
          icon: Icons.people_outline_rounded,
          selectedIcon: Icons.people_rounded,
        ),
        AdaptiveScaffoldDestination(
          label: 'Reports',
          icon: Icons.bar_chart_outlined,
          selectedIcon: Icons.bar_chart_rounded,
        ),
        AdaptiveScaffoldDestination(
          label: 'Settings',
          icon: Icons.settings_outlined,
          selectedIcon: Icons.settings_rounded,
        ),
      ],
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
    );
  }
}
