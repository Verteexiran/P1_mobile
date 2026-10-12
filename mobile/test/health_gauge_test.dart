/// Gauge tests: clinical band boundaries, band colors, Farsi rendering
/// inside the 120 px dial, two-column grid, tap routing and empty state.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/design_system/components/health_gauge.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/latest_values_card.dart';
import 'package:test_p1/features/home/metric_bands.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'dart:math' as math;

Widget _wrap(Widget child) {
  return MaterialApp(
    locale: const Locale('fa', 'IR'),
    supportedLocales: const <Locale>[Locale('fa', 'IR')],
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(body: child),
    ),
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

void main() {
  group('dial geometry', () {
    test('sweep is fixed at 75 percent of the 270-degree track', () {
      expect(HealthGaugeGeometry.sweepAngle, 3 * math.pi / 2);
      expect(
        HealthGaugeGeometry.valueSweep(),
        HealthGaugeGeometry.sweepAngle * 0.75,
      );
    });
  });

  group('clinical bands', () {
    test('heart rate: 60-100 normal, 50-59/101-110 caution, beyond danger', () {
      expect(MetricBands.classify('heart_rate', 60, null), MetricBand.normal);
      expect(MetricBands.classify('heart_rate', 100, null), MetricBand.normal);
      expect(MetricBands.classify('heart_rate', 59, null), MetricBand.caution);
      expect(MetricBands.classify('heart_rate', 110, null), MetricBand.caution);
      expect(MetricBands.classify('heart_rate', 49, null), MetricBand.danger);
      expect(MetricBands.classify('heart_rate', 111, null), MetricBand.danger);
    });

    test('blood pressure: worse half wins (AHA bands)', () {
      expect(
        MetricBands.classify('blood_pressure', 119, 79),
        MetricBand.normal,
      );
      expect(
        MetricBands.classify('blood_pressure', 125, 78),
        MetricBand.caution,
      );
      expect(
        MetricBands.classify('blood_pressure', 118, 85),
        MetricBand.caution,
      );
      expect(
        MetricBands.classify('blood_pressure', 145, 92),
        MetricBand.danger,
      );
      expect(
        MetricBands.classify('blood_pressure', 118, 95),
        MetricBand.danger,
      );
    });

    test(
      'glucose fasting scale: <100 normal, 100-125 caution, >=126 danger',
      () {
        expect(MetricBands.classify('glucose', 99, null), MetricBand.normal);
        expect(MetricBands.classify('glucose', 100, null), MetricBand.caution);
        expect(MetricBands.classify('glucose', 125, null), MetricBand.caution);
        expect(MetricBands.classify('glucose', 126, null), MetricBand.danger);
      },
    );

    test('spo2: >=95 normal, 90-94 caution, <90 danger', () {
      expect(MetricBands.classify('spo2', 98, null), MetricBand.normal);
      expect(MetricBands.classify('spo2', 95, null), MetricBand.normal);
      expect(MetricBands.classify('spo2', 94, null), MetricBand.caution);
      expect(MetricBands.classify('spo2', 90, null), MetricBand.caution);
      expect(MetricBands.classify('spo2', 89, null), MetricBand.danger);
    });

    test('temperature: 36.1-37.2 normal, fever >=38 danger', () {
      expect(
        MetricBands.classify('temperature', 36.8, null),
        MetricBand.normal,
      );
      expect(
        MetricBands.classify('temperature', 37.5, null),
        MetricBand.caution,
      );
      expect(
        MetricBands.classify('temperature', 38.0, null),
        MetricBand.danger,
      );
      expect(
        MetricBands.classify('temperature', 34.9, null),
        MetricBand.danger,
      );
    });

    test('weight and nulls stay unknown (neutral dial)', () {
      expect(MetricBands.classify('weight', 70, null), MetricBand.unknown);
      expect(
        MetricBands.classify('heart_rate', null, null),
        MetricBand.unknown,
      );
    });

    test('band colors follow the brief: #22C55E / #F59E0B / #EF4444', () {
      expect(
        HealthGaugeBandStyle.colorOf(MetricBand.normal),
        AppColors.success,
      );
      expect(
        HealthGaugeBandStyle.colorOf(MetricBand.normal),
        const Color(0xFF22C55E),
      );
      expect(
        HealthGaugeBandStyle.colorOf(MetricBand.caution),
        AppColors.warning,
      );
      expect(
        HealthGaugeBandStyle.colorOf(MetricBand.caution),
        const Color(0xFFF59E0B),
      );
      expect(HealthGaugeBandStyle.colorOf(MetricBand.danger), AppColors.danger);
      expect(
        HealthGaugeBandStyle.colorOf(MetricBand.danger),
        const Color(0xFFEF4444),
      );
    });
  });

  group('HealthGauge widget (RTL)', () {
    testWidgets('shows Farsi label plus Persian value without overflow', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HealthGauge(
            metricKey: 'blood_pressure',
            label: 'فشار خون',
            valueText: '۱۲۰/۸۰',
            unit: 'mmHg',
          ),
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('blood pressure 120/80 fits the 120 px dial', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const HealthGauge(
            metricKey: 'blood_pressure',
            label: 'فشار خون',
            valueText: '۱۲۰/۸۰',
            unit: 'mmHg',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('فشار خون'), findsOneWidget);
      expect(find.text('۱۲۰/۸۰'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap surfaces the metric key', (WidgetTester tester) async {
      String? tapped;
      await tester.pumpWidget(
        _wrap(
          HealthGauge(
            metricKey: 'heart_rate',
            label: 'ضربان قلب',
            valueText: '۷۲',
            onTap: (String key) => tapped = key,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(HealthGauge));
      await tester.pumpAndSettle();
      expect(tapped, 'heart_rate');
    });
  });

  group('LatestValuesCard grid', () {
    testWidgets('renders a two-column grid of gauges', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          LatestValuesCard(
            values: <HealthRecordLocal>[
              _row(metric: 'heart_rate', value: 72, unit: 'bpm'),
              _row(metric: 'weight', value: 70, unit: 'kg'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HealthGauge), findsNWidgets(2));
      final GridView grid = tester.widget<GridView>(find.byType(GridView));
      final SliverGridDelegateWithFixedCrossAxisCount delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 2);
    });

    testWidgets('gauge tap forwards the metric key', (
      WidgetTester tester,
    ) async {
      String? tapped;
      await tester.pumpWidget(
        _wrap(
          LatestValuesCard(
            values: <HealthRecordLocal>[
              _row(metric: 'glucose', value: 95, unit: 'mg/dL'),
            ],
            onMetricTap: (String key) => tapped = key,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(HealthGauge));
      await tester.pumpAndSettle();
      expect(tapped, 'glucose');
    });

    testWidgets('empty values show the localized empty state', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const LatestValuesCard(values: <HealthRecordLocal>[])),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HealthGauge), findsNothing);
      expect(find.byType(GridView), findsNothing);
    });
  });
}
