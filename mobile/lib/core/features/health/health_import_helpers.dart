/// M1: import helpers — probe lookup, unit conversion, ids, provenance.
library;

import 'package:test_p1/core/features/health/health_aggregation.dart';
import 'package:test_p1/core/features/health/health_metric_mapping.dart';
import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/health_sample.dart';

/// Finds a representative raw sample for [row] (provenance/client id).
RawHealthSample? probeFor(List<RawHealthSample> samples, AggregatedRecord row) {
  for (final RawHealthSample s in samples) {
    final MetricMapping? m = metricMappingFor(s.platformType);
    if (m != null &&
        m.metricKey == row.metricKey &&
        !s.startTimeUtc.isBefore(row.windowStartUtc) &&
        s.startTimeUtc.isBefore(row.windowEndUtc)) {
      return s;
    }
  }
  return null;
}

/// Converts a raw sample to its contract unit, or null to skip it.
double? convertSample(RawHealthSample sample) {
  final MetricMapping? mapping = metricMappingFor(sample.platformType);
  if (mapping == null) return null;
  if (mapping.metricKey == 'sleep' && sample.platformType == 'SLEEP_SESSION') {
    final double minutes =
        sample.endTimeUtc.difference(sample.startTimeUtc).inMilliseconds /
        60000.0;
    if (!minutes.isFinite || minutes <= 0) return null;
    return minutes;
  }
  return convertToContractUnit(sample.value, sample.unit, mapping);
}

/// Stable client id: platform + record id for raw rows, platform + metric
/// + window for summaries — re-imports hit the same id and skip.
String stableClientId(
  HealthPlatform platform,
  AggregatedRecord row,
  RawHealthSample? probe,
) {
  if (probe != null && row.sampleCount <= 1) {
    return 'hc-${platform.name}-${probe.platformRecordId}';
  }
  final int from = row.windowStartUtc.toUtc().millisecondsSinceEpoch;
  final int to = row.windowEndUtc.toUtc().millisecondsSinceEpoch;
  return 'hc-${platform.name}-${row.metricKey}-$from-$to';
}

/// Provenance JSON kept in `extra` (origin label, device kind, brand...).
String? provenanceExtra(
  HealthPlatform platform,
  RawHealthSample? probe,
  WatchBrand brand,
  AggregatedRecord row,
) {
  if (probe == null) return null;
  final String source = platform == HealthPlatform.android
      ? 'health_connect'
      : 'healthkit';
  final List<String> parts = <String>[
    '"source":"$source"',
    '"origin_label":${jsonStr(probe.originLabel)}',
    '"device_kind":"${probe.deviceKind.name}"',
    '"brand":"${brand.name}"',
    '"platform_type":${jsonStr(row.platformType)}',
    '"samples":${row.sampleCount}',
  ];
  if (probe.deviceModel != null) {
    parts.add('"device_model":${jsonStr(probe.deviceModel!)}');
  }
  return '{${parts.join(',')}}';
}

/// Minimal JSON string escaper (no extra dependency per rules.md).
String jsonStr(String raw) {
  final String esc = raw
      .replaceAll('\\', '\\\\')
      .replaceAll('"', '\\"')
      .replaceAll('\n', '\\n');
  return '"$esc"';
}
