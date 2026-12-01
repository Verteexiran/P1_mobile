import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/design_system/components/app_list.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/design_system/tokens.dart';

Widget harness(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('fa', 'IR'),
    home: Scaffold(body: child),
  );
}

Widget threeRows() {
  return AppListGroup(
    children: <Widget>[
      AppListRow(onTap: () {}, title: 'First', subtitle: 'One'),
      AppListRow(onTap: () {}, title: 'Second'),
      AppListRow(onTap: () {}, title: 'Third', subtitle: 'Three'),
    ],
  );
}

void main() {
  testWidgets('AppListGroup with three rows renders two dividers', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(harness(threeRows()));
    expect(find.byType(Divider), findsNWidgets(2));
  });

  testWidgets('dividers use the outline color', (WidgetTester tester) async {
    await tester.pumpWidget(harness(threeRows()));
    final AppThemeTokens tokens =
        tester.element(find.byType(AppListGroup)).tokens;
    for (final Divider divider
        in tester.widgetList<Divider>(find.byType(Divider))) {
      expect(divider.color, tokens.outline);
    }
  });

  testWidgets('group frame is a 1 px outline border with the card radius', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(harness(threeRows()));
    final AppThemeTokens tokens =
        tester.element(find.byType(AppListGroup)).tokens;
    final Material material = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(AppListGroup),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, tokens.surface);
    final RoundedRectangleBorder shape =
        material.shape! as RoundedRectangleBorder;
    expect(shape.side.width, AppSizes.borderWidth);
    expect(shape.side.color, tokens.outline);
    expect(shape.borderRadius, BorderRadius.circular(AppRadii.card));
  });

  testWidgets('subtitleWidget renders in place of the subtitle', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      harness(
        AppListGroup(
          children: <Widget>[
            AppListRow(
              onTap: () {},
              title: 'First',
              subtitleWidget: const Text('widget subtitle'),
            ),
          ],
        ),
      ),
    );
    expect(find.text('widget subtitle'), findsOneWidget);
  });

  testWidgets('a row with onTap null builds without error', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(harness(const AppListRow(onTap: null, title: 'Test')));
    expect(find.text('Test'), findsOneWidget);
  });

  test('subtitle and subtitleWidget together fail the assert', () {
    const String subtitle = 'a';
    expect(
      () => AppListRow(
        onTap: null,
        title: 'x',
        subtitle: subtitle,
        subtitleWidget: const SizedBox(),
      ),
      throwsAssertionError,
    );
  });
}