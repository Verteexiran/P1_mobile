/// Pure-Dart weekly report calculation.
///
/// No Flutter imports, no `DateTime.now()`. The reference instant (`now`) and
/// the Tehran offset (+03:30) are both inputs so results are deterministic and
/// timezone-independent.
///
/// Window: `[now - 7 days, now]`, inclusive on both ends, compared on the
/// record's UTC `measuredAtUtc` instant.
library;

import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/records_catalog.dart';

/// The offset of Iran Standard Time (IRST), always +03:30 with no DST.
const Duration kTehranOffset = Duration(hours: 3, minutes: 30);

/// One metric block produced for a metric that has at least one valued record
/// (`valueNum != null`) inside the window.
class WeeklyMetricBlock {
  const WeeklyMetricBlock({
    required this.metricType,
    required this.unit,
    required this.count,
    required this.average,
    required this.min,
    required this.max,
    required this.latestValue,
    required this.latestValueSecondary,
    required this.latestTime,
    required this.latestDisplay,
  });

  /// Free-string metric key, e.g. `heart_rate`, `blood_pressure`.
  final String metricType;

  /// The metric's fixed unit from [`ManualMetrics`], never converted.
  final String unit;

  /// Number of valued records for this metric inside the window.
  final int count;

  /// Mean of `valueNum`, rounded to one decimal for display.
  final double average;

  /// Minimum `valueNum`.
  final double min;

  /// Maximum `valueNum`.
  final double max;

  /// Latest `valueNum` (by `measuredAtUtc`).
  final double latestValue;

  /// Latest `valueNumSecondary` (diastolic for blood pressure), if any.
  final double? latestValueSecondary;

  /// Time of the latest value (UTC).
  final DateTime latestTime;

  /// Human display of the latest value. Blood pressure renders `sys/dia`.
  final String latestDisplay;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WeeklyMetricBlock &&
          runtimeType == other.runtimeType &&
          metricType == other.metricType &&
          unit == other.unit &&
          count == other.count &&
          average == other.average &&
          min == other.min &&
          max == other.max &&
          latestValue == other.latestValue &&
          latestValueSecondary == other.latestValueSecondary &&
          latestTime == other.latestTime &&
          latestDisplay == other.latestDisplay;

  @override
  int get hashCode => Object.hash(
    metricType,
    unit,
    count,
    average,
    min,
    max,
    latestValue,
    latestValueSecondary,
    latestTime,
    latestDisplay,
  );
}

/// One daily chart point, emitted only for Tehran days that hold data.
class WeeklyDailyPoint {
  const WeeklyDailyPoint({required this.date, required this.count});

  /// Tehran calendar date, `yyyy-mm-dd`.
  final String date;

  /// Number of valued records on that day.
  final int count;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WeeklyDailyPoint &&
          runtimeType == other.runtimeType &&
          date == other.date &&
          count == other.count;

  @override
  int get hashCode => Object.hash(date, count);
}

/// A reported limitation, expressed as a code rather than user-facing text.
class WeeklyLimitation {
  const WeeklyLimitation({required this.code, this.percent});

  /// `coverage_partial` or `informational_only`.
  final String code;

  /// Present for `coverage_partial`: the floored coverage percent (0..99).
  final int? percent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WeeklyLimitation &&
          runtimeType == other.runtimeType &&
          code == other.code &&
          percent == other.percent;

  @override
  int get hashCode => Object.hash(code, percent);
}

/// The result of [`WeeklyReport.compute`].
class WeeklyReportResult {
  const WeeklyReportResult({
    required this.blocks,
    required this.reason,
    required this.coveragePercent,
    required this.dailyPoints,
    required this.limitations,
  });

  /// One block per metric with data, sorted by metric key.
  final List<WeeklyMetricBlock> blocks;

  /// `no_records` or `no_metric_blocks`, otherwise `null`.
  final String? reason;

  /// Floored coverage percent: `(daysWithData * 100) ~/ 7`.
  final int coveragePercent;

  /// One point per Tehran day that holds data, sorted ascending.
  final List<WeeklyDailyPoint> dailyPoints;

  /// Limitation codes. `informational_only` whenever there is metric data;
  /// `coverage_partial` (with `percent`) when coverage is below 100.
  final List<WeeklyLimitation> limitations;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WeeklyReportResult &&
          runtimeType == other.runtimeType &&
          _listsEqual(blocks, other.blocks, (a, b) => a == b) &&
          reason == other.reason &&
          coveragePercent == other.coveragePercent &&
          _listsEqual(dailyPoints, other.dailyPoints, (a, b) => a == b) &&
          _listsEqual(limitations, other.limitations, (a, b) => a == b);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(blocks),
    reason,
    coveragePercent,
    Object.hashAll(dailyPoints),
    Object.hashAll(limitations),
  );
}

/// Compares two lists element-wise using [equal].
bool _listsEqual<T>(List<T> a, List<T> b, bool Function(T, T) equal) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!equal(a[i], b[i])) return false;
  }
  return true;
}

/// Weekly report calculation over local health records.
class WeeklyReport {
  const WeeklyReport._();

  /// Computes the weekly report for the window ending at [now].
  ///
  /// [now] is the reference instant (window end). [tehranOffset] is the Tehran
  /// offset (normally `kTehranOffset`). [records] are the local records to
  /// consider; only records inside the window are used.
  static WeeklyReportResult compute({
    required DateTime now,
    required Duration tehranOffset,
    required List<HealthRecordLocal> records,
  }) {
    final startMs = now
        .subtract(const Duration(days: 7))
        .millisecondsSinceEpoch;
    final endMs = now.millisecondsSinceEpoch;

    // Filter to the inclusive window, then deduplicate by clientRecordId,
    // keeping the first in-window occurrence (input order). Records outside
    // the window never shadow an in-window record with the same id.
    final seen = <String>{};
    final kept = <HealthRecordLocal>[];
    for (final record in records) {
      final ms = record.measuredAtUtc.millisecondsSinceEpoch;
      if (ms < startMs || ms > endMs) continue;
      if (seen.contains(record.clientRecordId)) continue;
      seen.add(record.clientRecordId);
      kept.add(record);
    }

    // No records at all in the window.
    if (kept.isEmpty) {
      return const WeeklyReportResult(
        blocks: <WeeklyMetricBlock>[],
        reason: 'no_records',
        coveragePercent: 0,
        dailyPoints: <WeeklyDailyPoint>[],
        limitations: <WeeklyLimitation>[],
      );
    }

    // Group kept records by metric.
    final byMetric = <String, List<HealthRecordLocal>>{};
    for (final record in kept) {
      byMetric
          .putIfAbsent(record.metricType, () => <HealthRecordLocal>[])
          .add(record);
    }

    final blocks = <WeeklyMetricBlock>[];
    final daysWithData = <String>{};
    final countsByDay = <String, int>{};
    bool hasMetricData = false;

    final metricTypes = byMetric.keys.toList()..sort();
    for (final metricType in metricTypes) {
      final valued = byMetric[metricType]!
          .where((record) => record.valueNum != null)
          .toList();
      if (valued.isEmpty) continue;
      hasMetricData = true;

      final unit = ManualMetrics.byKey(metricType).defaultUnit;
      final values = valued.map((record) => record.valueNum!).toList();
      final count = values.length;
      final sum = values.fold<double>(0, (a, b) => a + b);
      final average = double.parse((sum / count).toStringAsFixed(1));
      final min = values.reduce((a, b) => a < b ? a : b);
      final max = values.reduce((a, b) => a > b ? a : b);

      final latest = valued.reduce(
        (a, b) =>
            a.measuredAtUtc.millisecondsSinceEpoch >
                b.measuredAtUtc.millisecondsSinceEpoch
            ? a
            : b,
      );

      final latestValue = latest.valueNum!;
      final latestValueSecondary = latest.valueNumSecondary;
      final latestDisplay = _latestDisplay(
        metricType,
        latestValue,
        latestValueSecondary,
      );

      for (final record in valued) {
        final day = _tehranDate(record.measuredAtUtc, tehranOffset);
        daysWithData.add(day);
        countsByDay[day] = (countsByDay[day] ?? 0) + 1;
      }

      blocks.add(
        WeeklyMetricBlock(
          metricType: metricType,
          unit: unit,
          count: count,
          average: average,
          min: min,
          max: max,
          latestValue: latestValue,
          latestValueSecondary: latestValueSecondary,
          latestTime: latest.measuredAtUtc,
          latestDisplay: latestDisplay,
        ),
      );
    }

    // Records exist but none carry a measurable value.
    if (!hasMetricData) {
      return const WeeklyReportResult(
        blocks: <WeeklyMetricBlock>[],
        reason: 'no_metric_blocks',
        coveragePercent: 0,
        dailyPoints: <WeeklyDailyPoint>[],
        limitations: <WeeklyLimitation>[],
      );
    }

    final coveragePercent = (daysWithData.length * 100) ~/ 7;

    final limitations = <WeeklyLimitation>[
      const WeeklyLimitation(code: 'informational_only'),
    ];
    if (coveragePercent < 100) {
      limitations.add(
        WeeklyLimitation(code: 'coverage_partial', percent: coveragePercent),
      );
    }

    final dailyPoints =
        daysWithData
            .map((day) => WeeklyDailyPoint(date: day, count: countsByDay[day]!))
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));

    return WeeklyReportResult(
      blocks: blocks,
      reason: null,
      coveragePercent: coveragePercent,
      dailyPoints: dailyPoints,
      limitations: limitations,
    );
  }
}

/// Tehran civil date (`yyyy-mm-dd`) for a UTC instant, computed by adding the
/// offset and reading the resulting UTC calendar fields. Deterministic and
/// independent of the host time zone.
String _tehranDate(DateTime utc, Duration offset) {
  final localMs = utc.millisecondsSinceEpoch + offset.inMilliseconds;
  final d = DateTime.fromMillisecondsSinceEpoch(localMs, isUtc: true);
  return '${d.year}-${_two(d.month)}-${_two(d.day)}';
}

String _two(int n) => n.toString().padLeft(2, '0');

/// Display string for the latest value of a metric.
String _latestDisplay(String metricType, double value, double? secondary) {
  if (metricType == 'blood_pressure') {
    final dia = secondary;
    if (dia == null) return _compact(value);
    return '${_compact(value)}/${_compact(dia)}';
  }
  return _compact(value);
}

/// Formats a value, dropping a trailing `.0` for whole numbers.
String _compact(double value) {
  final rounded = double.parse(value.toStringAsFixed(1));
  if (rounded == rounded.roundToDouble()) {
    return rounded.round().toString();
  }
  return rounded.toStringAsFixed(1);
}
