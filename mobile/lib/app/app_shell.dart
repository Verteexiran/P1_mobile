import 'package:flutter/material.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The five bottom-navigation destinations, in order.
///
/// Each entry is (branch index, path, label, selected icon, unselected icon).
/// The shell is a [StatefulShellRoute], so switching tabs keeps each
/// branch's state and scroll position.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.child,
    required this.currentIndex,
    required this.onDestinationSelected,
  });

  final Widget child;
  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;

  static const List<
    ({int index, String path, IconData icon, IconData selectedIcon})
  >
  destinations =
      <({int index, String path, IconData icon, IconData selectedIcon})>[
        (
          index: 0,
          path: AppRoutes.home,
          icon: Icons.home_outlined,
          selectedIcon: Icons.home,
        ),
        (
          index: 1,
          path: AppRoutes.insights,
          icon: Icons.insights_outlined,
          selectedIcon: Icons.insights,
        ),
        (
          index: 2,
          path: AppRoutes.ai,
          icon: Icons.auto_awesome_outlined,
          selectedIcon: Icons.auto_awesome,
        ),
        (
          index: 3,
          path: AppRoutes.reports,
          icon: Icons.description_outlined,
          selectedIcon: Icons.description,
        ),
        (
          index: 4,
          path: AppRoutes.profile,
          icon: Icons.person_outline,
          selectedIcon: Icons.person,
        ),
      ];

  /// Localized label for the destination at [index].
  static String labelFor(BuildContext context, int index) {
    final AppLocalizations l10n = context.l10n;
    return switch (index) {
      0 => l10n.navHome,
      1 => l10n.navInsights,
      2 => l10n.navAi,
      3 => l10n.navReports,
      4 => l10n.navProfile,
      _ => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onDestinationSelected,
        // 72 px of bar gives every destination well over the 56 px
        // minimum tap target.
        height: 72,
        destinations: <Widget>[
          for (final ({
                IconData icon,
                IconData selectedIcon,
                int index,
                String path,
              })
              destination
              in destinations)
            NavigationDestination(
              key: ValueKey<String>('nav-${destination.index}'),
              icon: Icon(destination.icon),
              selectedIcon: Icon(destination.selectedIcon),
              label: labelFor(context, destination.index),
              tooltip: labelFor(context, destination.index),
            ),
        ],
      ),
    );
  }
}
