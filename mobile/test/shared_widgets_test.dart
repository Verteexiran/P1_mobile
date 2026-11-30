import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/design_system/components/app_list.dart';
import 'package:test_p1/design_system/components/value_text.dart';

/// Wraps [child] in the app's dark theme.
Widget harness(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('fa', 'IR'),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('ValueWithUnit with value ۷۲ and unit bpm renders both texts', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      harness(
        const ValueWithUnit(value: '۷۲', unit: 'bpm'),
      ),
    );
    expect(find.text('۷۲'), findsOneWidget);
    expect(find.text('bpm'), findsOneWidget);
  });

  testWidgets(
    'AppSegmented with three segments: tapping the second calls onChanged with its value',
    (WidgetTester tester) async {
      int? selected;
      await tester.pumpWidget(
        harness(
          AppSegmented<int>(
            segments: <AppSegment<int>>[
              AppSegment<int>(
                value: 1,
                label: 'یک',
                selected: true,
                onSelected: (_) {},
              ),
              AppSegment<int>(
                value: 2,
                label: 'دو',
                selected: false,
                onSelected: (_) {},
              ),
              AppSegment<int>(
                value: 3,
                label: 'سه',
                selected: false,
                onSelected: (_) {},
              ),
            ],
            selectedValue: 1,
            onChanged: (int value) => selected = value,
          ),
        ),
      );
      await tester.tap(find.text('دو').first);
      expect(selected, equals(2));
    },
  );

  testWidgets(
    'AppListGroup with three AppListRow children renders two Divider widgets',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        harness(
          AppListGroup(
            children: <Widget>[
              AppListRow(
                onTap: () {},
                title: 'اول',
                subtitle: 'سه',
              ),
              AppListRow(
                onTap: () {},
                title: 'دوم',
              ),
              AppListRow(
                onTap: () {},
                title: 'سوم',
                subtitle: 'چهار',
              ),
            ],
          ),
        ),
      );
      expect(find.byType(Divider), findsNWidgets(2));
    },
  );
}