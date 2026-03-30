import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';

class ShellScreen extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const ShellScreen({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppTheme.borderColor, width: 0.5),
          ),
        ),
        child: NavigationBar(
          backgroundColor: AppTheme.surfaceColor,
          indicatorColor:
              AppTheme.elevatedSurfaceColor, // To highlight selected item
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home, color: AppTheme.textMuted),
              selectedIcon: Icon(Icons.home, color: AppTheme.accentAmber),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.list, color: AppTheme.textMuted),
              selectedIcon: Icon(Icons.list, color: AppTheme.accentAmber),
              label: 'Transactions',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart, color: AppTheme.textMuted),
              selectedIcon: Icon(Icons.bar_chart, color: AppTheme.accentAmber),
              label: 'Insights',
            ),
            NavigationDestination(
              icon: Icon(Icons.autorenew, color: AppTheme.textMuted),
              selectedIcon: Icon(Icons.autorenew, color: AppTheme.accentAmber),
              label: 'Subscriptions',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings, color: AppTheme.textMuted),
              selectedIcon: Icon(Icons.settings, color: AppTheme.accentAmber),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
