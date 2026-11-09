import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/app/app_shell.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/features/reports/presentation/reports_tab.dart';
import 'package:test_p1/l10n/l10n.dart';

void main() {
  group('reports tab', () {
    testWidgets(
      'bottom bar has five destinations, reports tab fourth after AI',
      (WidgetTester tester) async {
        expect(AppShell.destinations, hasLength(5));
        final List<({int index, String path})> dests = AppShell.destinations
            .map((d) => (index: d.index, path: d.path))
            .toList();
        expect(dests[0].index, 0);
        expect(dests[0].path, AppRoutes.home);
        expect(dests[1].index, 1);
        expect(dests[1].path, AppRoutes.insights);
        expect(dests[2].index, 2);
        expect(dests[2].path, AppRoutes.ai);
        expect(dests[3].index, 4);
        expect(dests[3].path, AppRoutes.reports);
        expect(dests[4].index, 3);
        expect(dests[4].path, AppRoutes.profile);
      },
    );

    testWidgets('reports tab shows title and weekly item', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: const <Locale>[AppConfig.locale],
          locale: AppConfig.locale,
          builder: (context, child) => Directionality(
            textDirection: AppConfig.textDirection,
            child: child ?? const SizedBox.shrink(),
          ),
          home: const ReportsTab(),
        ),
      );
      final BuildContext context = tester.element(find.byType(ReportsTab));
      expect(find.text(context.l10n.reportsTitle), findsOneWidget);
      expect(find.text(context.l10n.weeklyReportItem), findsOneWidget);
    });
  });
}
