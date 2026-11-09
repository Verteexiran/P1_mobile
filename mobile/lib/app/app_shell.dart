import 'package:flutter/material.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The five bottom-navigation destinations, in order.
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

  static const List<Destination> destinations = <Destination>[
    // 1. Home
    Destination(
      index: 0,
      path: AppRoutes.home,
      icon: Icons.home_outlined,
      selectedIcon: Icons.home,
    ),
    // 2. Records
    Destination(
      index: 1,
      path: AppRoutes.records,
      icon: Icons.medical_services_outlined,
      selectedIcon: Icons.medical_services,
    ),
    // 3. Trends (Insights)
    Destination(
      index: 2,
      path: AppRoutes.insights,
      icon: Icons.trending_up_outlined,
      selectedIcon: Icons.trending_up,
    ),
    // 4. AI Assistant
    Destination(
      index: 3,
      path: AppRoutes.ai,
      icon: Icons.auto_awesome_outlined,
      selectedIcon: Icons.auto_awesome,
    ),
    // 5. Account
    Destination(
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
      1 => l10n.navRecords,
      2 => l10n.navInsights,
      3 => l10n.navAi,
      4 => l10n.navProfile,
      _ => '',
    };
  }

  /// Build the [NavigationDestination] widget for the destination at [index].
  NavigationDestination buildNavigationDestination(
    BuildContext context,
    int index,
  ) {
    final Destination dest = destinations[index];
    final Color unselectedColor = Theme.of(context).extension<AppThemeTokens>()?.textMuted ??
        const Color(0xFF71817C);
    final Color? selectedColor = Theme.of(context).extension<AppThemeTokens>()?.primary;

    return NavigationDestination(
      key: ValueKey<String>('nav-${dest.index}'),
      icon: Icon(dest.icon.color ?? unselectedColor, size: 24),
      selectedIcon: Icon(dest.selectedIcon.color ?? selectedColor ?? unselectedColor, size: 24),
      label: Text(labelFor(context, dest.index)),
      tooltip: labelFor(context, dest.index),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (int position) => onDestinationSelected(position),
        height: 72,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.none,
        elevation: 0,
        indicatorColor: Theme.of(context).extension<AppThemeTokens>()?.primarySoft,
        shadowColor: Colors.transparent,
        destinations: destinations.map(buildNavigationDestination).toList(),
      ),
    );
  }
}

/// A destination for the bottom navigation bar.
class Destination {
  const Destination({
    required this.index,
    required this.path,
    required this.icon,
    required this.selectedIcon,
  });

  final int index;
  final String path;
  final IconData icon;
  final IconData selectedIcon;
}
import 'package:flutter/material.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The five bottom-navigation destinations, in order.
/// Each entry is a [BottomNavigationDestination] with consistent styling.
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

  static const List<BottomNavigationDestination> destinations = <BottomNavigationDestination>[
    // 1. Home
    BottomNavigationDestination(
      icon: const Icon(Icons.home_outlined),
      selectedIcon: const Icon(Icons.home),
      label: const Text(AppLocalizations.navHome),
    ),

    // 2. Records
    BottomNavigationDestination(
      icon: const Icon(Icons.medical_services_outlined),
      selectedIcon: const Icon(Icons.medical_services),
      label: const Text(AppLocalizations.navRecords),
    ),

    // 3. Trends (Insights)
    BottomNavigationDestination(
      icon: const Icon(Icons.trending_up_outlined),
      selectedIcon: const Icon(Icons.trending_up),
      label: const Text(AppLocalizations.navInsights),
    ),

    // 4. AI Assistant
    BottomNavigationDestination(
      icon: const Icon(Icons.auto_awesome_outlined),
      selectedIcon: const Icon(Icons.auto_awesome),
      label: const Text(AppLocalizations.navAi),
    ),

    // 5. Account
    BottomNavigationDestination(
      icon: const Icon(Icons.person_outline),
      selectedIcon: const Icon(Icons.person),
      label: const Text(AppLocalizations.navProfile),
    ),
  ];

  /// Localized label for the destination at [index].
  static String labelFor(BuildContext context, int index) {
    final AppLocalizations l10n = context.l10n;
    return switch (index) {
      0 => l10n.navHome,
      1 => l10n.navRecords,
      2 => l10n.navInsights,
      3 => l10n.navAi,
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
        onDestinationSelected: (int position) => onDestinationSelected(position),
        height: 72,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.none,
        elevation: 0,
        indicatorColor: Theme.of(context).extension<AppThemeTokens>()?.primarySoft,
        shadowColor: Colors.transparent,
        destinations: destinations,
      ),
    );
  }
}

/// A bottom navigation destination with consistent styling.
/// This widget uses the app's color tokens for forest-green selection
/// and muted gray-green deselection, matching the overall warm-minimal aesthetic.
class BottomNavigationDestination extends StatelessWidget {
  const BottomNavigationDestination({
    super.key,
    required this.selectedIcon,
    required this.icon,
    required this.label,
    this.tooltip,
  });

  final Icon selectedIcon;
  final Icon icon;
  final Widget label;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppThemeTokens>()!;
    final Color selectedColor = tokens.primary;
    final Color unselectedColor = tokens.textMuted;

    return NavigationDestination(
      icon: Icon(icon.color ?? unselectedColor, size: 24),
      selectedIcon: Icon(selectedIcon.color ?? selectedColor ?? unselectedColor, size: 24),
      label: label,
      tooltip: tooltip,
    );
  }
}
import 'package:flutter/material.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The five bottom-navigation destinations, in order.
/// Each entry is a [BottomNavigationDestination] with consistent styling.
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

  static const List<BottomNavigationDestination> destinations = <BottomNavigationDestination>[
    // 1. Home
    BottomNavigationDestination(
      icon: const Icon(Icons.home_outlined),
      selectedIcon: const Icon(Icons.home),
      label: const Text(AppLocalizations.navHome),
    ),

    // 2. Records
    BottomNavigationDestination(
      icon: const Icon(Icons.medical_services_outlined),
      selectedIcon: const Icon(Icons.medical_services),
      label: const Text(AppLocalizations.navRecords),
    ),

    // 3. Trends (Insights)
    BottomNavigationDestination(
      icon: const Icon(Icons.trending_up_outlined),
      selectedIcon: const Icon(Icons.trending_up),
      label: const Text(AppLocalizations.navInsights),
    ),

    // 4. AI Assistant
    BottomNavigationDestination(
      icon: const Icon(Icons.auto_awesome_outlined),
      selectedIcon: const Icon(Icons.auto_awesome),
      label: const Text(AppLocalizations.navAi),
    ),

    // 5. Account
    BottomNavigationDestination(
      icon: const Icon(Icons.person_outline),
      selectedIcon: const Icon(Icons.person),
      label: const Text(AppLocalizations.navProfile),
    ),
  ];

  /// Localized label for the destination at [index].
  static String labelFor(BuildContext context, int index) {
    final AppLocalizations l10n = context.l10n;
    return switch (index) {
      0 => l10n.navHome,
      1 => l10n.navRecords,
      2 => l10n.navInsights,
      3 => l10n.navAi,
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
        onDestinationSelected: (int position) => onDestinationSelected(position),
        height: 72,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        clipBehavior: Clip.none,
        elevation: 0,
        indicatorColor: Theme.of(context).extension<AppThemeTokens>()?.primarySoft,
        shadowColor: Colors.transparent,
        destinations: destinations,
      ),
    );
  }
}

/// A bottom navigation destination with consistent styling.
/// This widget uses the app's color tokens for forest-green selection
/// and muted gray-green deselection, matching the overall warm-minimal aesthetic.
class BottomNavigationDestination extends StatelessWidget {
  const BottomNavigationDestination({
    super.key,
    required this.selectedIcon,
    required this.icon,
    required this.label,
    this.tooltip,
  });

  final Icon selectedIcon;
  final Icon icon;
  final Widget label;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<AppThemeTokens>()!;
    final Color selectedColor = tokens.primary;
    final Color unselectedColor = tokens.textMuted;

    return NavigationDestination(
      icon: Icon(icon.color ?? unselectedColor, size: 24),
      selectedIcon: Icon(selectedIcon.color ?? selectedColor ?? unselectedColor, size: 24),
      label: label,
      tooltip: tooltip,
    );
  }
}
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The four bottom-navigation destinations, in order.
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
          index: 4,
          path: AppRoutes.reports,
          icon: Icons.article_outlined,
          selectedIcon: Icons.article,
        ),
        (
          index: 3,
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
      3 => l10n.navProfile,
      4 => l10n.navReports,
      _ => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: destinations.indexWhere(
          (destination) => destination.index == currentIndex,
        ),
        onDestinationSelected: (int position) =>
            onDestinationSelected(destinations[position].index),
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
