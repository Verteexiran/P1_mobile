import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/features/reports/report_limitations_card.dart';
import 'package:test_p1/features/reports/report_markdown.dart';
import 'package:test_p1/l10n/l10n.dart';

/// F09 Markdown rendering smoke test: dark, RTL-safe, scrollable tables.
void main() {
  Future<void> pumpReport(
    WidgetTester t,
    String body,
    List<String> limitations,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        locale: AppConfig.locale,
        supportedLocales: const <Locale>[AppConfig.locale],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: AppTheme.dark,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: ListView(
              children: <Widget>[
                _L10nLimitations(items: limitations),
                ReportMarkdown(data: body),
              ],
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('renders headings, table cells and limitations', (
    WidgetTester t,
  ) async {
    await pumpReport(
      t,
      '# Weekly Summary\n\nPeriod: 2026-09-26 to 2026-10-02.\n\n'
      '| metric | avg |\n| --- | --- |\n| weight | 70 |\n',
      <String>['This report is informational and is not a medical diagnosis.'],
    );

    expect(find.textContaining('Weekly Summary'), findsWidgets);
    expect(find.textContaining('weight'), findsWidgets);
    expect(find.textContaining('70'), findsWidgets);
    expect(find.textContaining('not a medical diagnosis'), findsOneWidget);
    // Tables scroll horizontally instead of overflowing.
    expect(
      find.byWidgetPredicate(
        (Widget w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal,
      ),
      findsWidgets,
    );
  });

  testWidgets('empty body never throws', (WidgetTester t) async {
    await pumpReport(t, '', <String>[]);
    expect(t.takeException(), isNull);
  });
}

class _L10nLimitations extends StatelessWidget {
  const _L10nLimitations({required this.items});
  final List<String> items;
  @override
  Widget build(BuildContext context) {
    return ReportLimitationsCard(l: context.l10n, items: items);
  }
}
