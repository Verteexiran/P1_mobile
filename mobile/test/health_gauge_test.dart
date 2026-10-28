/// Minimal gauge tests: full-ring colors, fixed 84 dp ring, minimal
/// tiles only, centered 3-per-row wrap, bottom-sheet details, status
/// semantics, and no overflow at 360 dp with large text scale.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/design_system/components/health_gauge.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/latest_values_card.dart';
import 'package:test_p1/features/home/metric_bands.dart';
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

/// No-op tap target for the semantics test.
void _noopTap(String metricKey) {}

void main() {
  group('ring geometry', () {
    test('fixed full circle: 84 dp, 6 dp stroke, 18 dp badge', () {
      expect(HealthGaugeGeometry.diameter, 84);
      expect(HealthGaugeGeometry.stroke, 6);
      expect(HealthGaugeGeometry.badgeSize, 18);
      expect(HealthGaugeGeometry.badgeIconSize, 12);
      expect(HealthGaugeGeometry.colorDuration.inMilliseconds, 240);
    });

    test('legacy dark-palette band colors stay pinned', () {
      expect(
        HealthGaugeBandStyle.colorOf(MetricBand.normal),
        const Color(0xFF22C55E),
      );
      expect(
        HealthGaugeBandStyle.colorOf(MetricBand.caution),
        const Color(0xFFF59E0B),
      );
      expect(
        HealthGaugeBandStyle.colorOf(MetricBand.danger),
        const Color(0xFFEF4444),
      );
      expect(
        HealthGaugeBandStyle.colorOf(MetricBand.unknown),
        const Color(0xFF94A3B8),
      );
    });
  });

  group('ring color per status in light and dark', () {
    for (final bool dark in <bool>[false, true]) {
      testWidgets(dark ? 'dark tokens' : 'light tokens', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (BuildContext context) {
                final AppThemeTokens t = context.tokens;
                expect(
                  HealthGaugeBandStyle.colorOfStatus(
                    context,
                    MetricStatus.normal,
                  ),
                  t.success,
                );
                expect(
                  HealthGaugeBandStyle.colorOfStatus(
                    context,
                    MetricStatus.attention,
                  ),
                  t.warning,
                );
                expect(
                  HealthGaugeBandStyle.colorOfStatus(
                    context,
                    MetricStatus.danger,
                  ),
                  t.error,
                );
                expect(
                  HealthGaugeBandStyle.colorOfStatus(
                    context,
                    MetricStatus.none,
                  ),
                  t.outlineStrong,
                );
                return const SizedBox.shrink();
              },
            ),
            dark: dark,
          ),
        );
      });
    }

    test('badge icons per status; none has no badge', () {
      expect(
        HealthGaugeBandStyle.iconOfStatus(MetricStatus.normal),
        Icons.check,
      );
      expect(
        HealthGaugeBandStyle.iconOfStatus(MetricStatus.attention),
        Icons.priority_high,
      );
      expect(
        HealthGaugeBandStyle.iconOfStatus(MetricStatus.danger),
        Icons.error_outline,
      );
      expect(HealthGaugeBandStyle.iconOfStatus(MetricStatus.none), isNull);
      expect(HealthGaugeBandStyle.iconOf(MetricBand.unknown), isNull);
    });

    testWidgets('ring is one full circle; no partial-arc painter', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HealthGauge(
            metricKey: 'heart_rate',
            label: 'x',
            valueText: 'y',
            status: MetricStatus.normal,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final AnimatedContainer ring = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      final BoxDecoration decor = ring.decoration! as BoxDecoration;
      expect(decor.shape, BoxShape.circle);
      expect((decor.border! as Border).top.width, HealthGaugeGeometry.stroke);
      expect(
        find.descendant(
          of: find.byType(AnimatedContainer),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
    });
  });
  group('minimal tile content', () {
    testWidgets('tile shows ring value unit badge name and nothing else', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HealthGauge(
            metricKey: 'heart_rate',
            label: 'ضربان قلب',
            valueText: '۷۲',
            unit: 'bpm',
            status: MetricStatus.normal,
            bandLabel: 'طبیعی',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('۷۲'), findsOneWidget);
      expect(find.text('bpm'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      expect(find.text('ضربان قلب'), findsOneWidget);
      expect(find.byType(AnimatedContainer), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AnimatedContainer),
          matching: find.byType(CustomPaint),
        ),
        findsNothing,
      );
      // The old pill/hint/date presentation is gone.
      expect(find.textContaining('ثبت'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('no-range tile has no badge icon at all', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HealthGauge(
            metricKey: 'weight',
            label: 'وزن',
            valueText: '۷۰',
            unit: 'kg',
            status: MetricStatus.none,
            bandLabel: 'بدون محدوده',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNothing);
      expect(find.byIcon(Icons.priority_high), findsNothing);
      expect(find.byIcon(Icons.error_outline), findsNothing);
      expect(find.byType(AnimatedContainer), findsOneWidget);
    });

    testWidgets('danger tile colors the ring from the error token', (
      WidgetTester tester,
    ) async {
      late Color ringColor;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (BuildContext context) {
              ringColor = HealthGaugeBandStyle.colorOfStatus(
                context,
                MetricStatus.danger,
              );
              expect(ringColor, context.tokens.error);
              return const HealthGauge(
                metricKey: 'glucose',
                label: 'قند خون',
                valueText: '۸',
                unit: 'mg/dL',
                status: MetricStatus.danger,
                bandLabel: 'خارج از محدوده مرجع',
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final AnimatedContainer ring = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      final BoxDecoration decor = ring.decoration! as BoxDecoration;
      expect(decor.shape, BoxShape.circle);
      expect((decor.border! as Border).top.color, ringColor);
      expect(find.byIcon(Icons.error_outline), findsOneWidget);
    });

    testWidgets('semantics label carries name value unit status word', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HealthGauge(
            metricKey: 'heart_rate',
            label: 'ضربان قلب',
            valueText: '۷۲',
            unit: 'bpm',
            status: MetricStatus.normal,
            bandLabel: 'طبیعی',
            onTap: _noopTap,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final Semantics semantics = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byType(HealthGauge),
              matching: find.byType(Semantics),
            )
            .first,
      );
      final String label = semantics.properties.label ?? '';
      expect(label, contains('ضربان قلب'));
      expect(label, contains('۷۲'));
      expect(label, contains('bpm'));
      expect(label, contains('طبیعی'));
      expect(semantics.properties.button, isTrue);
    });
  });
  group('three-per-row layout', () {
    for (final int count in <int>[1, 2, 3, 4, 5, 7]) {
      testWidgets('$count tiles: no overflow, wrap stays centered', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          _wrapScroll(
            SizedBox(width: 360, child: LatestValuesCard(values: _rows(count))),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(HealthGauge), findsNWidgets(count));
        final Wrap wrap = tester.widget<Wrap>(
          find.descendant(
            of: find.byType(LatestValuesCard),
            matching: find.byType(Wrap),
          ),
        );
        expect(wrap.alignment, WrapAlignment.center);
        expect(wrap.spacing, AppSpacing.lg);
      });
    }

    testWidgets('5 metrics land as 3 tiles then a centered row of 2', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapScroll(
          SizedBox(width: 360, child: LatestValuesCard(values: _rows(5))),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HealthGauge), findsNWidgets(5));
      final List<Rect> rects = find
          .byType(HealthGauge)
          .evaluate()
          .map<Rect>((Element e) {
            final RenderBox box = e.renderObject! as RenderBox;
            return box.localToGlobal(Offset.zero) & box.size;
          })
          .toList(growable: false);
      final double firstTop = rects.first.top;
      final int secondRow = rects
          .where((Rect r) => r.top > firstTop + 4)
          .length;
      expect(secondRow, 2);
    });

    testWidgets('section is H4 title plus one disclaimer only', (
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
      expect(find.byType(HealthGauge), findsNWidgets(2));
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
      expect(find.byType(HealthGauge), findsNothing);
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

      await tester.tap(find.text('ضربان قلب'));
      await tester.pumpAndSettle();

      // Tile label plus sheet heading.
      expect(find.text('ضربان قلب'), findsNWidgets(2));
      expect(find.text('۷۲ bpm'), findsOneWidget);
      expect(find.text('طبیعی'), findsOneWidget);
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
      await tester.tap(find.text('قند خون'));
      await tester.pumpAndSettle();
      expect(find.text('مقدار را بررسی کنید'), findsOneWidget);
      expect(find.text('خارج از محدوده مرجع'), findsOneWidget);
    });
  });

  group('no overflow at 360 dp', () {
    testWidgets('7 tiles at 1.3x text scale render without overflow', (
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
      expect(find.byType(HealthGauge), findsNWidgets(7));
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
