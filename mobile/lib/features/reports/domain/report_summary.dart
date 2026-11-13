/// Pure-Dart report metric summaries and status rules.
///
/// Reuses [`MetricRanges`] (Home's reference-range logic) so Home and Report
/// never disagree. No Flutter imports, no `DateTime.now()` inside — the
/// summary is a pure function of its inputs.
library;

import 'package:test_p1/features/home/domain/metric_ranges.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/records_catalog.dart';
import 'package:test_p1/features/reports/domain/report_period.dart';

/// Status of a whole metric summary within a period.
enum ReportStatus { green, yellow, red, noData, noStatus }

/// Minimum valid readings required to assign a color status. 1-2 readings
/// yield `noData` (values still reported), 0 readings yields `noStatus`.
const int kMinReadingsForStatus = 3;

/// At-most out-of-range share for `yellow` (20%).
const double kYellowMaxShare = 0.20;

/// Extreme reading margin as a fraction of a range bound.
const double kExtremeMargin = 0.25;

/// One metric's summary within a period.
class MetricSummary {
  const MetricSummary({
    required this.metricKey,
    this.unit,
    required this.highestValue,
    required this.highestAt,
    required this.lowestValue,
    required this.lowestAt,
    this.highestSecondary,
    this.lowestSecondary,
    required this.average,
    this.averageSecondary,
    required this.count,
    required this.outOfRangeCount,
    required this.status,
  });

  final String metricKey;
  final String? unit;
  final double? highestValue;
  final DateTime? highestAt;
  final double? lowestValue;
  final DateTime? lowestAt;
  final double? highestSecondary;
  final double? lowestSecondary;
  final double average;
  final double? averageSecondary;
  final int count;
  final int outOfRangeCount;
  final ReportStatus status;
}

/// The result of computing a report for one period.
class ReportResult {
  const ReportResult({
    required this.period,
    required this.summaries,
    required this.ignoredInvalidCount,
  });

  final ReportPeriod period;
  final List<MetricSummary> summaries;
  final int ignoredInvalidCount;
}

/// Whether a raw numeric value is an invalid reading that must be ignored.
bool _isInvalidReading(HealthRecordLocal r) {
  final v = r.valueNum;
  if (v == null || !v.isFinite) return true;
  if (v < 0 && r.metricType != 'temperature') return true;
  return false;
}

/// True when a reading's status puts it outside its normal range.
bool _isOutOfRange(MetricStatus s) =>
    s == MetricStatus.attention || s == MetricStatus.danger;

/// Color status for a metric from its counts, reusing Home's range logic.
ReportStatus _statusForMetric(
  String metricKey,
  int count,
  int outOfRangeCount,
  int extremeCount,
) {
  if (count == 0) return ReportStatus.noStatus;
  if (count < kMinReadingsForStatus) return ReportStatus.noData;
  if (metricKey == 'weight') return ReportStatus.noStatus;
  final double share = outOfRangeCount / count;
  if (share == 0) return ReportStatus.green;
  if (share <= kYellowMaxShare && extremeCount == 0) {
    return ReportStatus.yellow;
  }
  return ReportStatus.red;
}

/// Computes a deterministic report result for [readings] within [period].
///
/// Only readings with `start <= measuredAtUtc < end` count. Invalid readings
/// are ignored and tallied in [ReportResult.ignoredInvalidCount].
ReportResult computeReport(List<HealthRecordLocal> readings, ReportPeriod period) {
  final valid = <HealthRecordLocal>[];
  int ignoredInvalid = 0;
  for (final r in readings) {
    final t = r.measuredAtUtc;
    final inPeriod = !t.isBefore(period.start) && t.isBefore(period.end);
    if (!inPeriod) continue;
    if (_isInvalidReading(r)) {
      ignoredInvalid += 1;
      continue;
    }
    valid.add(r);
  }

  final byMetric = <String, List<HealthRecordLocal>>{};
  for (final r in valid) {
    byMetric.putIfAbsent(r.metricType, () => <HealthRecordLocal>[]).add(r);
  }

  final summaries = <MetricSummary>[];
  // Include every catalog metric so a metric with zero readings is reported
  // as empty (noStatus) rather than omitted.
  for (final metric in ManualMetrics.all) {
    final metricReadings = byMetric[metric.key] ?? <HealthRecordLocal>[];
    summaries.add(_summarize(metric.key, metric.defaultUnit, metricReadings));
  }
  summaries.sort((a, b) => a.metricKey.compareTo(b.metricKey));

  return ReportResult(
    period: period,
    summaries: summaries,
    ignoredInvalidCount: ignoredInvalid,
  );
}

MetricSummary _summarize(
  String metricKey,
  String defaultUnit,
  List<HealthRecordLocal> readings,
) {
  if (readings.isEmpty) {
    return MetricSummary(
      metricKey: metricKey,
      unit: defaultUnit,
      highestValue: null,
      highestAt: null,
      lowestValue: null,
      lowestAt: null,
      highestSecondary: null,
      lowestSecondary: null,
      average: 0.0,
      averageSecondary: null,
      count: 0,
      outOfRangeCount: 0,
      status: ReportStatus.noStatus,
    );
  }

  double? highestValue;
  DateTime? highestAt;
  double? highestSecondary;
  double? lowestValue;
  DateTime? lowestAt;
  double? lowestSecondary;
  double sum = 0;
  double sumSecondary = 0;
  int count = 0;
  int outOfRangeCount = 0;
  int extremeCount = 0;

  for (final r in readings) {
    final v = r.valueNum;
    if (v == null) continue;
    final sec = r.valueNumSecondary;
    final eval = MetricRanges.evaluate(metricKey, v, sec, r.unit);
    if (_isOutOfRange(eval.status)) outOfRangeCount += 1;
    if (eval.implausible) extremeCount += 1;

    final now = r.measuredAtUtc;
    if (highestValue == null || v > highestValue) {
      highestValue = v;
      highestAt = now;
      highestSecondary = sec;
    }
    if (lowestValue == null || v < lowestValue) {
      lowestValue = v;
      lowestAt = now;
      lowestSecondary = sec;
    }
    sum += v;
    if (sec != null) sumSecondary += sec;
    count += 1;
  }

  final average = count == 0 ? 0.0 : sum / count;
  final averageSecondary = count == 0 ? null : sumSecondary / count;
  final status = _statusForMetric(
    metricKey,
    count,
    outOfRangeCount,
    extremeCount,
  );

  return MetricSummary(
    metricKey: metricKey,
    unit: readings.first.unit,
    highestValue: highestValue,
    highestAt: highestAt,
    lowestValue: lowestValue,
    lowestAt: lowestAt,
    highestSecondary: highestSecondary,
    lowestSecondary: lowestSecondary,
    average: average,
    averageSecondary: averageSecondary,
    count: count,
    outOfRangeCount: outOfRangeCount,
    status: status,
  );
}