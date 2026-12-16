import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/app_constants.dart';
import '../providers/locale_provider.dart';
import 'advisor/smart_advisor_screen.dart';
import 'home/home_screen.dart';
import 'period/period_tracker_screen.dart';
import 'settings/settings_screen.dart';
import 'wellness/wellness_hub_screen.dart';

/// Main 5-Tab Bottom Navigation Shell:
/// 1. Home  2. Cycle  3. AI Assistant  4. Wellness  5. Profile
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  void _switchTab(int index) {
    if (index >= 0 && index < 5) {
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocaleProvider>();
    final cs = Theme.of(context).colorScheme;

    final pages = [
      HomeScreen(onNavigateTab: _switchTab),
      const PeriodTrackerScreen(embeddedInTab: true),
      const SmartAdvisorScreen(embeddedInTab: true),
      const WellnessHubScreen(),
      const SettingsScreen(embeddedInTab: true),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _switchTab,
        backgroundColor: cs.surface,
        indicatorColor: AppColors.lavender.withValues(alpha: 0.2),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon:
                const Icon(Icons.home_rounded, color: AppColors.lavenderDark),
            label: l10n.t('nav_home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon:
                const Icon(Icons.calendar_month_rounded, color: AppColors.pink),
            label: l10n.t('nav_cycle'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_awesome_outlined),
            selectedIcon: const Icon(Icons.auto_awesome_rounded,
                color: AppColors.lavenderDark),
            label: l10n.t('nav_ai'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.spa_outlined),
            selectedIcon:
                const Icon(Icons.spa_rounded, color: AppColors.mintDark),
            label: l10n.t('nav_wellness'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded,
                color: AppColors.lavenderDark),
            label: l10n.t('nav_profile'),
          ),
        ],
      ),
    );
  }
}
