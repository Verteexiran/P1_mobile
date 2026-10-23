/// M1: aggregation of high-frequency samples to contract granularity.
///
/// Heart rate -> hourly summaries (average). Steps -> daily totals. Sleep ->
/// sessions as they arrive (already session-shaped). Never invents,
/// estimates, or fills missing data: empty windows produce no rows.
library;

import 'package:test_p1/core/features/health/health_aggregation_b.dart';
import 'package:test_p1/core/features/health/health_aggregation_c.dart';
import 'package:test_p1/core/features/health/health_metric_mapping.dart';
import 'package:test_p1/core/features/health/health_sample.dart';

/// One aggregated row ready for the import service.
class AggregatedRecord {
  const AggregatedRecord({
    required this.metricKey,
    required this.valueNum,
    this.valueNumSecondary,
    required this.unit,
    required this.measuredAtUtc,
    required this.windowStartUtc,
    required this.windowEndUtc,
    required this.sampleCount,
    required this.platformType,
  });

  /// Backend `metric_type`.
  final String metricKey;

  /// Aggregated value (average / total / duration).
  final double valueNum;

  /// Diastolic half of a paired blood pressure row, else null.
  final double? valueNumSecondary;

  /// Contract unit (from [MetricMapping.contractUnit]).
  final String unit;

  /// Representative timestamp (hour/day start).
  final DateTime measuredAtUtc;

  /// Aggregation window, UTC.
  final DateTime windowStartUtc;

  /// Aggregation window end, UTC.
  final DateTime windowEndUtc;

  /// How many raw samples went into this row.
  final int sampleCount;

  /// Platform type the samples came from (provenance/debugging).
  final String platformType;
}

/// Aggregates [samples] of already-mapped contract metrics.
///
/// [convert] maps a raw sample value to the contract unit, or null to skip
/// the sample. Blood pressure systolic/diastolic pairs sharing the same
/// hour window become one row; lone halves stay systolic-only with a null
/// secondary (never fabricated).
List<AggregatedRecord> aggregateSamples(
  List<RawHealthSample> samples, {
  double? Function(RawHealthSample sample)? convert,
}) {
  if (samples.isEmpty) return <AggregatedRecord>[];
  final Map<String, List<RawHealthSample>> byMetric =
      <String, List<RawHealthSample>>{};
  for (final RawHealthSample sample in samples) {
    final MetricMapping? mapping = metricMappingFor(sample.platformType);
    if (mapping == null) continue;
    byMetric
        .putIfAbsent(mapping.metricKey, () => <RawHealthSample>[])
        .add(sample);
  }
  final List<AggregatedRecord> out = <AggregatedRecord>[];
  for (final MapEntry<String, List<RawHealthSample>> entry
      in byMetric.entries) {
    switch (entry.key) {
      case 'heart_rate':
      case 'spo2':
      case 'temperature':
      case 'weight':
      case 'glucose':
        out.addAll(hourlyAverages(entry.key, entry.value, convert: convert));
        break;
      case 'steps':
        out.addAll(dailyTotals(entry.key, entry.value, convert: convert));
        break;
      case 'sleep':
        out.addAll(sleepSessions(entry.value, convert: convert));
        break;
      case 'blood_pressure':
        out.addAll(bloodPressurePairs(entry.value, convert: convert));
        break;
      default:
        break;
    }
  }
  out.sort(
    (AggregatedRecord a, AggregatedRecord b) =>
        a.measuredAtUtc.compareTo(b.measuredAtUtc),
  );
  return out;
}

/// Hour bucket start in UTC.
DateTime hourStart(DateTime t) => DateTime.utc(t.year, t.month, t.day, t.hour);
