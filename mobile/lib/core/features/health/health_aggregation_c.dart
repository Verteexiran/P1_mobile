/// M1: sleep + blood pressure helpers (part of health_aggregation.dart).
library;

import 'package:test_p1/core/features/health/health_aggregation.dart';
import 'package:test_p1/core/features/health/health_metric_mapping.dart';
import 'package:test_p1/core/features/health/health_sample.dart';

/// Sleep sessions pass through (already session-shaped).
List<AggregatedRecord> sleepSessions(
  List<RawHealthSample> samples, {
  double? Function(RawHealthSample sample)? convert,
}) {
  if (samples.isEmpty) return <AggregatedRecord>[];
  final MetricMapping? mapping = metricMappingFor(samples.first.platformType);
  if (mapping == null) return <AggregatedRecord>[];
  final List<AggregatedRecord> out = <AggregatedRecord>[];
  for (final RawHealthSample sample in samples) {
    final double? minutes = convert != null ? convert(sample) : sample.value;
    if (minutes == null || !minutes.isFinite) continue;
    out.add(
      AggregatedRecord(
        metricKey: 'sleep',
        valueNum: minutes,
        unit: mapping.contractUnit,
        measuredAtUtc: sample.startTimeUtc,
        windowStartUtc: sample.startTimeUtc,
        windowEndUtc: sample.endTimeUtc,
        sampleCount: 1,
        platformType: sample.platformType,
      ),
    );
  }
  return out;
}

/// Pairs systolic/diastolic samples sharing an hour into one row.
List<AggregatedRecord> bloodPressurePairs(
  List<RawHealthSample> samples, {
  double? Function(RawHealthSample sample)? convert,
}) {
  if (samples.isEmpty) return <AggregatedRecord>[];
  final MetricMapping? mapping = metricMappingFor(samples.first.platformType);
  if (mapping == null) return <AggregatedRecord>[];
  final Map<DateTime, List<RawHealthSample>> buckets =
      <DateTime, List<RawHealthSample>>{};
  for (final RawHealthSample sample in samples) {
    buckets
        .putIfAbsent(hourStart(sample.startTimeUtc), () => <RawHealthSample>[])
        .add(sample);
  }
  final List<AggregatedRecord> out = <AggregatedRecord>[];
  for (final MapEntry<DateTime, List<RawHealthSample>> entry
      in buckets.entries) {
    double? sys;
    double? dia;
    DateTime end = entry.key.add(const Duration(hours: 1));
    for (final RawHealthSample sample in entry.value) {
      final double? value = convert != null ? convert(sample) : sample.value;
      if (value == null || !value.isFinite) continue;
      if (sample.platformType == 'BLOOD_PRESSURE_SYSTOLIC') {
        sys ??= value;
      } else if (sample.platformType == 'BLOOD_PRESSURE_DIASTOLIC') {
        dia ??= value;
      }
      if (sample.endTimeUtc.isAfter(end)) end = sample.endTimeUtc;
    }
    if (sys == null && dia == null) continue;
    out.add(
      AggregatedRecord(
        metricKey: 'blood_pressure',
        valueNum: sys ?? dia!,
        valueNumSecondary: sys != null ? dia : null,
        unit: mapping.contractUnit,
        measuredAtUtc: entry.key,
        windowStartUtc: entry.key,
        windowEndUtc: end,
        sampleCount: entry.value.length,
        platformType: 'BLOOD_PRESSURE_SYSTOLIC',
      ),
    );
  }
  return out;
}
