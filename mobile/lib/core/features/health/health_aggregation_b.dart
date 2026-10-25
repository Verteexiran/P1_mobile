/// M1: hourly/daily aggregation helpers (part of health_aggregation.dart).
library;

import 'package:test_p1/core/features/health/health_aggregation.dart';
import 'package:test_p1/core/features/health/health_metric_mapping.dart';
import 'package:test_p1/core/features/health/health_sample.dart';

/// Day bucket start in UTC.
DateTime dayStart(DateTime t) => DateTime.utc(t.year, t.month, t.day);

/// Hourly averages for point metrics (heart rate, spo2, ...).
List<AggregatedRecord> hourlyAverages(
  String metricKey,
  List<RawHealthSample> samples, {
  double? Function(RawHealthSample sample)? convert,
}) {
  if (samples.isEmpty) return <AggregatedRecord>[];
  final MetricMapping? mapping = metricMappingFor(samples.first.platformType);
  if (mapping == null) return <AggregatedRecord>[];
  final Map<DateTime, List<double>> buckets = <DateTime, List<double>>{};
  final Map<DateTime, DateTime> ends = <DateTime, DateTime>{};
  for (final RawHealthSample sample in samples) {
    final double? value = convert != null ? convert(sample) : sample.value;
    if (value == null || !value.isFinite) continue;
    final DateTime hour = hourStart(sample.startTimeUtc);
    buckets.putIfAbsent(hour, () => <double>[]).add(value);
    final DateTime end = sample.endTimeUtc.isAfter(hour)
        ? sample.endTimeUtc
        : hour.add(const Duration(hours: 1));
    final DateTime? prev = ends[hour];
    if (prev == null || end.isAfter(prev)) ends[hour] = end;
  }
  final List<AggregatedRecord> out = <AggregatedRecord>[];
  for (final MapEntry<DateTime, List<double>> entry in buckets.entries) {
    if (entry.value.isEmpty) continue;
    double sum = 0;
    for (final double v in entry.value) {
      sum += v;
    }
    out.add(
      AggregatedRecord(
        metricKey: metricKey,
        valueNum: sum / entry.value.length,
        unit: mapping.contractUnit,
        measuredAtUtc: entry.key,
        windowStartUtc: entry.key,
        windowEndUtc:
            ends[entry.key] ?? entry.key.add(const Duration(hours: 1)),
        sampleCount: entry.value.length,
        platformType: samples.first.platformType,
      ),
    );
  }
  return out;
}

/// Daily totals for steps.
List<AggregatedRecord> dailyTotals(
  String metricKey,
  List<RawHealthSample> samples, {
  double? Function(RawHealthSample sample)? convert,
}) {
  if (samples.isEmpty) return <AggregatedRecord>[];
  final MetricMapping? mapping = metricMappingFor(samples.first.platformType);
  if (mapping == null) return <AggregatedRecord>[];
  final Map<DateTime, double> totals = <DateTime, double>{};
  final Map<DateTime, int> counts = <DateTime, int>{};
  for (final RawHealthSample sample in samples) {
    final double? value = convert != null ? convert(sample) : sample.value;
    if (value == null || !value.isFinite) continue;
    final DateTime day = dayStart(sample.startTimeUtc);
    totals[day] = (totals[day] ?? 0) + value;
    counts[day] = (counts[day] ?? 0) + 1;
  }
  return <AggregatedRecord>[
    for (final MapEntry<DateTime, double> entry in totals.entries)
      AggregatedRecord(
        metricKey: metricKey,
        valueNum: entry.value,
        unit: mapping.contractUnit,
        measuredAtUtc: entry.key,
        windowStartUtc: entry.key,
        windowEndUtc: entry.key.add(const Duration(days: 1)),
        sampleCount: counts[entry.key] ?? 0,
        platformType: samples.first.platformType,
      ),
  ];
}
