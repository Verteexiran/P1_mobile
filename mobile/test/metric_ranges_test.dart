/// Single source of truth range tests: implausible readings are danger
/// with the check-value hint, the worse blood pressure half wins, and
/// unknown metrics or units never default to normal.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/features/home/domain/metric_ranges.dart';

void main() {
  group('implausible values are danger, never normal', () {
    test('glucose 8 mg/dL is danger plus implausible', () {
      final MetricEvaluation ev = MetricRanges.evaluate(
        'glucose',
        8,
        null,
        'mg/dL',
      );
      expect(ev.status, MetricStatus.danger);
      expect(ev.implausible, isTrue);
      expect(MetricRanges.isImplausible('glucose', 8, null, 'mg/dL'), isTrue);
    });

    test('blood pressure 15/10 is danger plus implausible', () {
      final MetricEvaluation ev = MetricRanges.evaluate(
        'blood_pressure',
        15,
        10,
        'mmHg',
      );
      expect(ev.status, MetricStatus.danger);
      expect(ev.implausible, isTrue);
    });

    test('extreme heart rate is danger plus implausible', () {
      final MetricEvaluation low = MetricRanges.evaluate(
        'heart_rate',
        5,
        null,
        'bpm',
      );
      expect(low.status, MetricStatus.danger);
      expect(low.implausible, isTrue);
      final MetricEvaluation high = MetricRanges.evaluate(
        'heart_rate',
        400,
        null,
        'bpm',
      );
      expect(high.status, MetricStatus.danger);
      expect(high.implausible, isTrue);
    });

    test('implausible weight is danger so the hint still appears', () {
      final MetricEvaluation tiny = MetricRanges.evaluate(
        'weight',
        4,
        null,
        'kg',
      );
      expect(tiny.status, MetricStatus.danger);
      expect(tiny.implausible, isTrue);
      final MetricEvaluation huge = MetricRanges.evaluate(
        'weight',
        500,
        null,
        'kg',
      );
      expect(huge.status, MetricStatus.danger);
      expect(huge.implausible, isTrue);
    });

    test('implausible temperature and spo2 are danger plus implausible', () {
      expect(
        MetricRanges.evaluate('temperature', 25, null, 'C').status,
        MetricStatus.danger,
      );
      expect(
        MetricRanges.evaluate('temperature', 25, null, 'C').implausible,
        isTrue,
      );
      expect(
        MetricRanges.evaluate('spo2', 40, null, '%').status,
        MetricStatus.danger,
      );
      expect(MetricRanges.evaluate('spo2', 40, null, '%').implausible, isTrue);
    });

    test('implausible glucose in mmol/L converts before judging', () {
      // 0.4 mmol/L is about 7.2 mg/dL, far below any plausible reading.
      final MetricEvaluation ev = MetricRanges.evaluate(
        'glucose',
        0.4,
        null,
        'mmol/L',
      );
      expect(ev.status, MetricStatus.danger);
      expect(ev.implausible, isTrue);
    });
  });

  group('blood pressure: worse half wins', () {
    test('normal reading stays normal', () {
      expect(
        MetricRanges.classify('blood_pressure', 119, 79, 'mmHg'),
        MetricStatus.normal,
      );
      expect(
        MetricRanges.classify('blood_pressure', 110, 70, 'mmHg'),
        MetricStatus.normal,
      );
    });

    test('one elevated half raises the whole reading to attention', () {
      expect(
        MetricRanges.classify('blood_pressure', 125, 78, 'mmHg'),
        MetricStatus.attention,
      );
      expect(
        MetricRanges.classify('blood_pressure', 118, 85, 'mmHg'),
        MetricStatus.attention,
      );
      expect(
        MetricRanges.classify('blood_pressure', 139, 79, 'mmHg'),
        MetricStatus.attention,
      );
      expect(
        MetricRanges.classify('blood_pressure', 119, 89, 'mmHg'),
        MetricStatus.attention,
      );
    });

    test('one dangerous half makes the whole reading danger', () {
      expect(
        MetricRanges.classify('blood_pressure', 145, 92, 'mmHg'),
        MetricStatus.danger,
      );
      expect(
        MetricRanges.classify('blood_pressure', 118, 95, 'mmHg'),
        MetricStatus.danger,
      );
    });

    test('plausible but out-of-range halves are not implausible', () {
      expect(
        MetricRanges.isImplausible('blood_pressure', 180, 110, 'mmHg'),
        isFalse,
      );
    });
  });

  group('never defaults to normal', () {
    test('unknown metric key is none, even with a plausible value', () {
      final MetricEvaluation ev = MetricRanges.evaluate(
        'steps',
        5000,
        null,
        null,
      );
      expect(ev.status, MetricStatus.none);
      expect(ev.implausible, isFalse);
      expect(
        MetricRanges.classify('steps', 5000, null, null),
        MetricStatus.none,
      );
    });

    test('null values are none', () {
      expect(
        MetricRanges.classify('heart_rate', null, null, 'bpm'),
        MetricStatus.none,
      );
      expect(
        MetricRanges.classify('blood_pressure', null, null, 'mmHg'),
        MetricStatus.none,
      );
    });

    test('unknown unit is none, even inside the normal numeric range', () {
      expect(
        MetricRanges.classify('glucose', 95, null, 'weird-unit'),
        MetricStatus.none,
      );
      expect(
        MetricRanges.classify('temperature', 37, null, 'K'),
        MetricStatus.none,
      );
    });

    test('weight has no range: a normal weight is none, not normal', () {
      final MetricEvaluation ev = MetricRanges.evaluate(
        'weight',
        70,
        null,
        'kg',
      );
      expect(ev.status, MetricStatus.none);
      expect(ev.implausible, isFalse);
    });
  });

  group('per-unit reference scales', () {
    test('glucose mmol/L converts to mg/dL before classifying', () {
      // 5.5 mmol/L is about 99.1 mg/dL: normal on the fasting scale.
      expect(
        MetricRanges.classify('glucose', 5.5, null, 'mmol/L'),
        MetricStatus.normal,
      );
      // 15 mmol/L is about 270 mg/dL: danger on the fasting scale.
      expect(
        MetricRanges.classify('glucose', 15, null, 'mmol/L'),
        MetricStatus.danger,
      );
    });

    test('glucose fasting scale boundaries', () {
      expect(
        MetricRanges.classify('glucose', 99, null, 'mg/dL'),
        MetricStatus.normal,
      );
      expect(
        MetricRanges.classify('glucose', 100, null, 'mg/dL'),
        MetricStatus.attention,
      );
      expect(
        MetricRanges.classify('glucose', 125, null, 'mg/dL'),
        MetricStatus.attention,
      );
      expect(
        MetricRanges.classify('glucose', 126, null, 'mg/dL'),
        MetricStatus.danger,
      );
    });

    test('temperature in Fahrenheit converts before classifying', () {
      // 98.6 F is exactly 37.0 C: normal.
      expect(
        MetricRanges.classify('temperature', 98.6, null, 'F'),
        MetricStatus.normal,
      );
      expect(
        MetricRanges.classify('temperature', 102, null, 'F'),
        MetricStatus.danger,
      );
    });
  });

  group('arcFraction', () {
    test('heart rate maps the 30-180 display scale onto 0..1', () {
      expect(MetricRanges.arcFraction('heart_rate', 30, null, 'bpm'), 0.0);
      expect(MetricRanges.arcFraction('heart_rate', 105, null, 'bpm'), 0.5);
      expect(MetricRanges.arcFraction('heart_rate', 180, null, 'bpm'), 1.0);
      expect(MetricRanges.arcFraction('heart_rate', 250, null, 'bpm'), 1.0);
      expect(MetricRanges.arcFraction('heart_rate', 10, null, 'bpm'), 0.0);
    });

    test('blood pressure uses the systolic half of the 70-200 scale', () {
      expect(MetricRanges.arcFraction('blood_pressure', 135, 90, 'mmHg'), 0.5);
      expect(MetricRanges.arcFraction('blood_pressure', 70, null, 'mmHg'), 0.0);
    });

    test('glucose and spo2 scales position the arc', () {
      expect(MetricRanges.arcFraction('glucose', 175, null, 'mg/dL'), 0.5);
      expect(MetricRanges.arcFraction('spo2', 90, null, '%'), 0.5);
    });

    test('weight and unknown keys have no scale: null means neutral', () {
      expect(MetricRanges.arcFraction('weight', 70, null, 'kg'), isNull);
      expect(MetricRanges.arcFraction('steps', 5000, null, null), isNull);
      expect(MetricRanges.arcFraction('heart_rate', null, null, 'bpm'), isNull);
    });
  });
}
