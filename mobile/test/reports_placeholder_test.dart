import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/app/app_shell.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/app/compact_icon_nav_bar.dart';
import 'package:test_p1/features/reports/presentation/reports_tab.dart';
import 'package:test_p1/l10n/l10n.dart';

Widget _localizedApp({required Widget child}) => ProviderScope(
  child: MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: const <Locale>[AppConfig.locale],
    locale: AppConfig.locale,
    builder: (context, child) => Directionality(
      textDirection: AppConfig.textDirection,
      child: child ?? const SizedBox.shrink(),
    ),
    home: child,
  ),
);

void main() {
  group('reports placeholder', () {
    testWidgets('renders the localized report title without errors', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_localizedApp(child: const ReportsTab()));
      final AppLocalizations l10n = AppLocalizations.of(
        tester.element(find.byType(ReportsTab)),
      );
      expect(find.text(l10n.reportsTitle), findsWidgets);
    });
  });

  group('bottom navigation', () {
    testWidgets('switches to the Report tab and back without exceptions', (
      WidgetTester tester,
    ) async {
      int selectedIndex = 0;
      await tester.pumpWidget(
        _localizedApp(
          child: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return CompactIconNavBar(
                items: <CompactIconNavBarItem>[
                  for (final destination in AppShell.destinations)
                    CompactIconNavBarItem(
                      icon: destination.icon,
                      selectedIcon: destination.selectedIcon,
                      label: AppShell.labelFor(context, destination.index),
                    ),
                ],
                selectedIndex: selectedIndex,
                onTap: (int index) {
                  selectedIndex = index;
                  setState(() {});
                },
              );
            },
          ),
        ),
      );

      // Switch to the Metrics tab (index 1).
      await tester.tap(find.byKey(const ValueKey<String>('nav-1')));
      expect(selectedIndex, 1);

      // Switch back to Home (index 0).
      await tester.tap(find.byKey(const ValueKey<String>('nav-0')));
      expect(selectedIndex, 0);
    });
  });
}
