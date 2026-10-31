import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/reports/domain/weekly_report.dart';

const Duration _tehranOffset = Duration(hours: 3, minutes: 30);

// Fixed reference instant: 2026-11-01T12:00:00Z.
// Tehran local time = 2026-11-01 15:30 (+03:30).
// Window: [2026-10-25T12:00:00Z, 2026-11-01T12:00:00Z] inclusive.
final DateTime _now = DateTime.utc(2026, 11, 1, 12, 0, 0);
final DateTime _windowStart = DateTime.utc(2026, 10, 25, 12, 0, 0);
final DateTime _windowEnd = DateTime.utc(2026, 11, 1, 12, 0, 0);

HealthRecordLocal _record({
  required String clientRecordId,
  required String metricType,
  required double value,
  double? secondary,
  required DateTime measuredAtUtc,
}) {
  return HealthRecordLocal(
    clientRecordId: clientRecordId,
    metricType: metricType,
    valueNum: value,
    valueNumSecondary: secondary,
    measuredAtUtc: measuredAtUtc,
    ownerKey: 'owner',
    createdAtUtc: measuredAtUtc,
    updatedAtUtc: measuredAtUtc,
  );
}

WeeklyReportResult _compute(List<HealthRecordLocal> records) =>
    WeeklyReport.compute(
      now: _now,
      tehranOffset: _tehranOffset,
      records: records,
    );

WeeklyMetricBlock _blockFor(List<WeeklyMetricBlock> blocks, String metricType) {
  final found = blocks.where((b) => b.metricType == metricType).toList();
  expect(found, hasLength(1));
  return found.single;
}

void main() {
  group('window boundaries', () {
    test('record exactly at start and end are included; one second before start excluded', () {
      final result = _compute([
        _record(
          clientRecordId: 'a',
          metricType: 'heart_rate',
          value: 70,
          measuredAtUtc: _windowStart,
        ),
        _record(
          clientRecordId: 'b',
          metricType: 'heart_rate',
          value: 80,
          measuredAtUtc: _windowEnd,
        ),
        _record(
          clientRecordId: 'c',
          metricType: 'heart_rate',
          value: 90,
          measuredAtUtc: _windowStart.subtract(const Duration(seconds: 1)),
        ),
      ]);
      expect(result.reason, isNull);
      final hr = _blockFor(result.blocks, 'heart_rate');
      expect(hr.count, 2);
      expect(hr.average, 75.0);
    });

    test('record exactly one second after end is excluded', () {
      final result = _compute([
        _record(
          clientRecordId: 'a',
          metricType: 'heart_rate',
          value: 70,
          measuredAtUtc: _windowEnd,
        ),
        _record(
          clientRecordId: 'b',
          metricType: 'heart_rate',
          value: 80,
          measuredAtUtc: _windowEnd.add(const Duration(seconds: 1)),
        ),
      ]);
      final hr = _blockFor(result.blocks, 'heart_rate');
      expect(hr.count, 1);
    });
  });

  group('deduplication', () {
    test('two records with the same client record id count once', () {
      final result = _compute([
        _record(
          clientRecordId: 'dup',
          metricType: 'heart_rate',
          value: 60,
          measuredAtUtc: DateTime.utc(2026, 10, 26, 12),
        ),
        _record(
          clientRecordId: 'dup',
          metricType: 'heart_rate',
          value: 90,
          measuredAtUtc: DateTime.utc(2026, 10, 27, 12),
        ),
      ]);
      final hr = _blockFor(result.blocks, 'heart_rate');
      expect(hr.count, 1);
      expect(hr.average, 60.0);
    });
  });

  group('coverage', () {
    List<HealthRecordLocal> fiveDays() {
      final days = <int>[25, 26, 27, 28, 29];
      return days
          .map((d) {
            return _record(
              clientRecordId: 'day$d',
              metricType: 'heart_rate',
              value: 70.0,
              measuredAtUtc: DateTime.utc(2026, 10, d, 12),
            );
          })
          .toList(growable: false);
    }

    List<HealthRecordLocal> sevenDays() {
      final days = <int>[25, 26, 27, 28, 29, 30, 31];
      return days
          .map((d) {
            return _record(
              clientRecordId: 'day$d',
              metricType: 'heart_rate',
              value: 70.0,
              measuredAtUtc: DateTime.utc(2026, 10, d, 12),
            );
          })
          .toList(growable: false);
    }

    test('5 days out of 7 gives coverage 71 percent rounded down plus coverage_partial', () {
      final result = _compute(fiveDays());
      expect(result.coveragePercent, 71);
      expect(
        result.limitations,
        contains(const WeeklyLimitation(code: 'coverage_partial', percent: 71)),
      );
      expect(
        result.limitations,
        contains(const WeeklyLimitation(code: 'informational_only')),
      );
    });

    test('7 days out of 7 gives coverage 100 and no coverage_partial', () {
      final result = _compute(sevenDays());
      expect(result.coveragePercent, 100);
      expect(
        result.limitations,
        isNot(
          contains(
            const WeeklyLimitation(code: 'coverage_partial', percent: 100),
          ),
        ),
      );
      expect(
        result.limitations,
        contains(const WeeklyLimitation(code: 'informational_only')),
      );
    });
  });

  group('reasons', () {
    test('no records in the window returns no_records', () {
      final result = _compute([
        _record(
          clientRecordId: 'a',
          metricType: 'heart_rate',
          value: 70,
          measuredAtUtc: _windowStart.subtract(const Duration(days: 1)),
        ),
      ]);
      expect(result.reason, 'no_records');
      expect(result.blocks, isEmpty);
      expect(result.coveragePercent, 0);
    });

    test('records with no metric data return no_metric_blocks', () {
      final result2 = _compute([
        HealthRecordLocal(
          clientRecordId: 'a',
          metricType: 'heart_rate',
          valueNum: null,
          measuredAtUtc: DateTime.utc(2026, 10, 26, 12),
          ownerKey: 'owner',
          createdAtUtc: DateTime.utc(2026, 10, 26, 12),
          updatedAtUtc: DateTime.utc(2026, 10, 26, 12),
        ),
      ]);
      expect(result2.reason, 'no_metric_blocks');
      expect(result2.blocks, isEmpty);
    });
  });

  group('units and averages', () {
    test('average and latest use the metric fixed unit; blood pressure latest shows sys/dia', () {
      final result = _compute([
        _record(
          clientRecordId: 'hr',
          metricType: 'heart_rate',
          value: 72,
          measuredAtUtc: DateTime.utc(2026, 10, 26, 12),
        ),
        _record(
          clientRecordId: 'glu',
          metricType: 'glucose',
          value: 95,
          measuredAtUtc: DateTime.utc(2026, 10, 26, 13),
        ),
        _record(
          clientRecordId: 'bp1',
          metricType: 'blood_pressure',
          value: 120,
          secondary: 80,
          measuredAtUtc: DateTime.utc(2026, 10, 26, 14),
        ),
        _record(
          clientRecordId: 'bp2',
          metricType: 'blood_pressure',
          value: 140,
          secondary: 90,
          measuredAtUtc: DateTime.utc(2026, 10, 26, 15),
        ),
      ]);

      final hr = _blockFor(result.blocks, 'heart_rate');
      expect(hr.unit, 'bpm');
      expect(hr.latestDisplay, '72');

      final glu = _blockFor(result.blocks, 'glucose');
      expect(glu.unit, 'mg/dL');

      final bp = _blockFor(result.blocks, 'blood_pressure');
      expect(bp.unit, 'mmHg');
      expect(bp.latestValue, 140);
      expect(bp.latestValueSecondary, 90);
      expect(bp.latestDisplay, '140/90');
    });

    test('average rounded to one decimal', () {
      final result = _compute([
        _record(
          clientRecordId: 'a',
          metricType: 'heart_rate',
          value: 1,
          measuredAtUtc: DateTime.utc(2026, 10, 26, 12),
        ),
        _record(
          clientRecordId: 'b',
          metricType: 'heart_rate',
          value: 1,
          measuredAtUtc: DateTime.utc(2026, 10, 26, 13),
        ),
        _record(
          clientRecordId: 'c',
          metricType: 'heart_rate',
          value: 2,
          measuredAtUtc: DateTime.utc(2026, 10, 26, 14),
        ),
      ]);
      final hr = _blockFor(result.blocks, 'heart_rate');
      expect(hr.count, 3);
      expect(hr.average, 1.3);
      expect(hr.min, 1);
      expect(hr.max, 2);
    });
  });

  group('daily chart', () {
    test('no point for a day without data', () {
      final result = _compute([
        _record(
          clientRecordId: 'd1',
          metricType: 'heart_rate',
          value: 70,
          measuredAtUtc: DateTime.utc(2026, 10, 25, 12),
        ),
        _record(
          clientRecordId: 'd2',
          metricType: 'heart_rate',
          value: 70,
          measuredAtUtc: DateTime.utc(2026, 10, 27, 12),
        ),
        _record(
          clientRecordId: 'd3',
          metricType: 'heart_rate',
          value: 70,
          measuredAtUtc: DateTime.utc(2026, 10, 29, 12),
        ),
      ]);
      expect(result.dailyPoints, hasLength(3));
      expect(
        result.dailyPoints.map((p) => p.date),
        containsAll(['2026-10-25', '2026-10-27', '2026-10-29']),
      );
      expect(
        result.dailyPoints.map((p) => p.date),
        isNot(contains('2026-10-26')),
      );
    });
  });

  group('determinism', () {
    test('same input and same now give the same result', () {
      final records = [
        _record(
          clientRecordId: 'a',
          metricType: 'heart_rate',
          value: 70,
          measuredAtUtc: DateTime.utc(2026, 10, 26, 12),
        ),
        _record(
          clientRecordId: 'b',
          metricType: 'glucose',
          value: 95,
          measuredAtUtc: DateTime.utc(2026, 10, 27, 13),
        ),
      ];
      final a = _compute(records);
      final b = _compute(records);
      expect(a, b);
    });
  });
}
