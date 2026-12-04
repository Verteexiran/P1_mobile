/// Home latest-values tests: one list group, status dots, bottom-sheet
/// details, and no overflow at 360 dp with large text scale.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/design_system/components/app_list.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/latest_values_card.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

Widget _themed(Widget child, {required bool dark, double textScale = 1}) {
  return MaterialApp(
    locale: const Locale('fa', 'IR'),
    supportedLocales: const <Locale>[Locale('fa', 'IR')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: buildAppTheme(isDarkMode: dark),
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: child),
      ),
    ),
  );
}

Widget _wrap(Widget child, {bool dark = false}) => _themed(child, dark: dark);

/// Like [_wrap], but the body scrolls so multi-row grids never hit the
/// 600 px test-surface height (the real home screen scrolls too).
Widget _wrapScroll(Widget child, {bool dark = false, double textScale = 1}) {
  return _themed(
    SingleChildScrollView(
      child: Align(alignment: AlignmentDirectional.topStart, child: child),
    ),
    dark: dark,
    textScale: textScale,
  );
}

HealthRecordLocal _row({
  required String metric,
  double? value,
  double? secondary,
  String? unit,
}) {
  final DateTime now = DateTime.utc(2026, 1, 10, 8);
  return HealthRecordLocal(
    ownerKey: 'tester',
    clientRecordId: 'c-$metric',
    metricType: metric,
    valueNum: value,
    valueNumSecondary: secondary,
    unit: unit,
    measuredAtUtc: now,
    createdAtUtc: now,
    updatedAtUtc: now,
  );
}

List<HealthRecordLocal> _rows(int count) {
  const List<String> metrics = <String>[
    'heart_rate',
    'blood_pressure',
    'glucose',
    'weight',
    'spo2',
    'temperature',
    'steps',
  ];
  const List<double?> vals = <double?>[72, 120, 95, 70, 97, 37, 5000];
  const List<double?> secs = <double?>[null, 80, null, null, null, null, null];
  const List<String?> units = <String?>[
    'bpm',
    'mmHg',
    'mg/dL',
    'kg',
    '%',
    'C',
    null,
  ];
  return List<HealthRecordLocal>.generate(
    count,
    (int i) => _row(
      metric: metrics[i % metrics.length],
      value: vals[i % vals.length],
      secondary: secs[i % secs.length],
      unit: units[i % units.length],
    ),
  );
}

void main() {
  group('three-per-row layout', () {
    for (final int count in <int>[1, 2, 3, 4, 5, 7]) {
      testWidgets('$count rows: no overflow in one group', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _wrapScroll(
            SizedBox(width: 360, child: LatestValuesCard(values: _rows(count))),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(AppListGroup), findsOneWidget);
        expect(find.byType(AppListRow), findsNWidgets(count));
      });
    }

    testWidgets('5 metrics render as 5 rows in order', (
      WidgetTester tester,
    ) async {
      late AppLocalizations l;
      await tester.pumpWidget(
        _wrapScroll(
          Builder(
            builder: (BuildContext context) {
              l = context.l10n;
              return SizedBox(
                width: 360,
                child: LatestValuesCard(values: _rows(5)),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppListRow), findsNWidgets(5));
      // Rows render top-to-bottom in input-record order.
      final List<Rect> rects = find
          .byType(AppListRow)
          .evaluate()
          .map<Rect>((Element e) {
            final RenderBox box = e.renderObject! as RenderBox;
            return box.localToGlobal(Offset.zero) & box.size;
          })
          .toList(growable: false);
      for (int i = 1; i < rects.length; i++) {
        expect(rects[i].top, greaterThan(rects[i - 1].top - 4));
      }
      // Metric names match the first 5 input records, in order.
      expect(find.text(l.metricHeartRate), findsOneWidget);
      expect(find.text(l.metricBloodPressure), findsOneWidget);
      expect(find.text(l.metricGlucose), findsOneWidget);
      expect(find.text(l.metricWeight), findsOneWidget);
      expect(find.text(l.metricSpo2), findsOneWidget);
    });

    testWidgets('row status dot is primary for normal, warning for out of range', (
      WidgetTester tester,
    ) async {
      late AppThemeTokens t;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (BuildContext context) {
              t = context.tokens;
              return SizedBox(
                width: 360,
                child: LatestValuesCard(
                  values: <HealthRecordLocal>[
                    _row(metric: 'heart_rate', value: 72, unit: 'bpm'),
                    _row(metric: 'glucose', value: 8, unit: 'mg/dL'),
                  ],
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StatusDot), findsNWidgets(2));
      expect(
        tester.widget<StatusDot>(find.byType(StatusDot).first).color,
        t.primary,
      );
      expect(
        tester.widget<StatusDot>(find.byType(StatusDot).last).color,
        t.warning,
      );
      // Never danger or error.
      expect(
        tester.widget<StatusDot>(find.byType(StatusDot).first).color,
        isNot(t.danger),
      );
      expect(
        tester.widget<StatusDot>(find.byType(StatusDot).first).color,
        isNot(t.error),
      );
      expect(
        tester.widget<StatusDot>(find.byType(StatusDot).last).color,
        isNot(t.danger),
      );
      expect(
        tester.widget<StatusDot>(find.byType(StatusDot).last).color,
        isNot(t.error),
      );
    });

    testWidgets('section is title plus one disclaimer only, no gauge', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_wrap(LatestValuesCard(values: _rows(2))));
      await tester.pumpAndSettle();
      expect(find.text('آخرین مقادیر'), findsOneWidget);
      expect(
        find.text(
          'راهنما بر اساس محدوده‌های مرجع عمومی است و تشخیص پزشکی نیست.',
        ),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppListGroup), findsOneWidget);
      // Legacy heavy layout pieces are gone.
      expect(find.textContaining('دقیقه'), findsNothing);
      expect(find.textContaining('ساعت'), findsNothing);
    });

    testWidgets('empty values render the empty caption, no rings', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const LatestValuesCard(values: <HealthRecordLocal>[])),
      );
      await tester.pumpAndSettle();
      expect(find.text('هنوز مقداری ثبت نشده است.'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('temperature unit shows degree-C, never bare C', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          LatestValuesCard(
            values: <HealthRecordLocal>[
              _row(metric: 'temperature', value: 37, unit: 'C'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('°C'), findsOneWidget);
      expect(find.text('C'), findsNothing);
    });
  });
  group('bottom sheet details', () {
    testWidgets('tap opens sheet with value date status and trend button', (
      WidgetTester tester,
    ) async {
      String? tapped;
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 360,
            child: LatestValuesCard(
              values: <HealthRecordLocal>[
                _row(metric: 'heart_rate', value: 72, unit: 'bpm'),
              ],
              onMetricTap: (String metric) => tapped = metric,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('مشاهده روند'), findsNothing);

      await tester.tap(find.byType(AppListRow).first);
      await tester.pumpAndSettle();

      // Row title plus sheet heading.
      expect(find.text('ضربان قلب'), findsNWidgets(2));
      expect(find.text('۷۲ bpm'), findsOneWidget);
      expect(find.text('طبیعی'), findsNWidgets(2));
      expect(
        find.text(JalaliDates.dateTime(DateTime.utc(2026, 1, 10, 8))),
        findsOneWidget,
      );
      expect(find.text('مشاهده روند'), findsOneWidget);
      expect(tapped, isNull);

      await tester.tap(find.text('مشاهده روند'));
      await tester.pumpAndSettle();
      expect(find.text('مشاهده روند'), findsNothing);
      expect(tapped, 'heart_rate');
    });

    testWidgets('no onMetricTap hides the trend button', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 360,
            child: LatestValuesCard(
              values: <HealthRecordLocal>[
                _row(metric: 'heart_rate', value: 72, unit: 'bpm'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('ضربان قلب'));
      await tester.pumpAndSettle();
      expect(find.text('۷۲ bpm'), findsOneWidget);
      expect(find.text('مشاهده روند'), findsNothing);
    });

    testWidgets('implausible danger sheet shows the check-value hint', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 360,
            child: LatestValuesCard(
              values: <HealthRecordLocal>[
                _row(metric: 'glucose', value: 8, unit: 'mg/dL'),
              ],
              onMetricTap: (String metric) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AppListRow).first);
      await tester.pumpAndSettle();
      expect(find.text('مقدار را بررسی کنید'), findsOneWidget);
      expect(find.text('خارج از محدوده مرجع'), findsNWidgets(2));
    });
  });

  group('no overflow at 360 dp', () {
    testWidgets('7 rows at 1.3x text scale render without overflow', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapScroll(
          SizedBox(width: 360, child: LatestValuesCard(values: _rows(7))),
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AppListRow), findsNWidgets(7));
    });

    testWidgets('title row and disclaimer do not overflow at 1.5x', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapScroll(
          SizedBox(width: 360, child: LatestValuesCard(values: _rows(2))),
          textScale: 1.5,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
