/// F07: DTOs for the frozen `/analytics/*` contract (docs/api/analytics.md).
///
/// Parsing is tolerant: unknown keys are ignored (ADR-0004 additive-only
/// v1), every missing value becomes `null` or a documented default — a
/// withheld number is never replaced by a guess. Display code decides what
/// "null" means ("insufficient data"), never the DTO.
library;

/// Coverage of a window: how many buckets held data.
class AnalyticsCoverage {
  const AnalyticsCoverage({
    required this.basis,
    required this.expected,
    required this.observed,
    required this.ratio,
  });

  factory AnalyticsCoverage.fromJson(Map<String, Object?> json) {
    return AnalyticsCoverage(
      basis: json['basis'] as String? ?? '',
      expected: (json['expected'] as num?)?.toInt() ?? 0,
      observed: (json['observed'] as num?)?.toInt() ?? 0,
      ratio: (json['ratio'] as num?)?.toDouble() ?? 0,
    );
  }

  final String basis;
  final int expected;
  final int observed;
  final double ratio;
}

/// OLS trend of bucket averages. `direction` is `insufficient_data` when
/// fewer than 3 buckets hold data; `percentChange` is null on a zero base.
class TrendResult {
  const TrendResult({
    required this.direction,
    required this.change,
    required this.percentChange,
    required this.pointsUsed,
  });

  factory TrendResult.fromJson(Map<String, Object?> json) {
    return TrendResult(
      direction: json['direction'] as String? ?? 'insufficient_data',
      change: (json['change'] as num?)?.toDouble(),
      percentChange: (json['percent_change'] as num?)?.toDouble(),
      pointsUsed: (json['points_used'] as num?)?.toInt() ?? 0,
    );
  }

  final String direction;
  final double? change;
  final double? percentChange;
  final int pointsUsed;

  /// True when the server refused to draw a direction from too few points.
  bool get isInsufficient => direction == 'insufficient_data';
}

/// Personal baseline (mean/sd over prior history only).
class BaselineStats {
  const BaselineStats({
    required this.sampleCount,
    required this.mean,
    required this.stddev,
    required this.sufficient,
    this.unit = '',
  });

  factory BaselineStats.fromJson(Map<String, Object?> json) {
    return BaselineStats(
      unit: json['unit'] as String? ?? '',
      sampleCount: (json['sample_count'] as num?)?.toInt() ?? 0,
      mean: (json['mean'] as num?)?.toDouble(),
      stddev: (json['stddev'] as num?)?.toDouble(),
      sufficient: (json['sufficient'] as bool?) ?? false,
    );
  }

  final String unit;
  final int sampleCount;
  final double? mean;
  final double? stddev;
  final bool sufficient;
}

/// One bucket of a trends series. Empty buckets are omitted by the server,
/// so `date` values may be non-contiguous — the chart draws those as gaps.
class TrendPoint {
  const TrendPoint({
    required this.date,
    required this.avg,
    required this.min,
    required this.max,
    required this.count,
  });

  factory TrendPoint.fromJson(Map<String, Object?> json) {
    return TrendPoint(
      date: json['date'] as String? ?? '',
      avg: (json['avg'] as num?)?.toDouble(),
      min: (json['min'] as num?)?.toDouble(),
      max: (json['max'] as num?)?.toDouble(),
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }

  final String date;
  final double? avg;
  final double? min;
  final double? max;
  final int count;
}

/// `series[]` entry of `GET /analytics/trends`.
class MetricSeries {
  const MetricSeries({
    required this.metricType,
    required this.unit,
    required this.granularity,
    required this.points,
    required this.coverage,
    required this.trend,
    this.baseline,
    this.periodStart = '',
    this.periodEnd = '',
  });

  factory MetricSeries.fromJson(Map<String, Object?> json) {
    final Map<String, Object?> period = json['period'] is Map<String, Object?>
        ? json['period']! as Map<String, Object?>
        : const <String, Object?>{};
    return MetricSeries(
      metricType: json['metric_type'] as String? ?? '',
      unit: json['unit'] as String? ?? '',
      granularity: json['granularity'] as String? ?? 'day',
      periodStart: period['start'] as String? ?? '',
      periodEnd: period['end'] as String? ?? '',
      points:
          (json['points'] as List<Object?>?)
              ?.whereType<Map<String, Object?>>()
              .map(TrendPoint.fromJson)
              .toList() ??
          const <TrendPoint>[],
      coverage: json['coverage'] is Map<String, Object?>
          ? AnalyticsCoverage.fromJson(
              json['coverage']! as Map<String, Object?>,
            )
          : const AnalyticsCoverage(
              basis: '',
              expected: 0,
              observed: 0,
              ratio: 0,
            ),
      trend: json['trend'] is Map<String, Object?>
          ? TrendResult.fromJson(json['trend']! as Map<String, Object?>)
          : const TrendResult(
              direction: 'insufficient_data',
              change: null,
              percentChange: null,
              pointsUsed: 0,
            ),
      baseline: json['baseline'] is Map<String, Object?>
          ? BaselineStats.fromJson(json['baseline']! as Map<String, Object?>)
          : null,
    );
  }

  final String metricType;
  final String unit;
  final String granularity;
  final String periodStart;
  final String periodEnd;
  final List<TrendPoint> points;
  final AnalyticsCoverage coverage;
  final TrendResult trend;
  final BaselineStats? baseline;
}

/// `GET /analytics/trends` response body.
class TrendsResponse {
  const TrendsResponse({required this.series, required this.generatedAt});

  factory TrendsResponse.fromJson(Map<String, Object?> json) {
    return TrendsResponse(
      series:
          (json['series'] as List<Object?>?)
              ?.whereType<Map<String, Object?>>()
              .map(MetricSeries.fromJson)
              .toList() ??
          const <MetricSeries>[],
      generatedAt: json['generated_at'] as String? ?? '',
    );
  }

  final List<MetricSeries> series;
  final String generatedAt;

  /// The first series — the endpoint is always queried for one metric.
  MetricSeries? get first => series.isEmpty ? null : series.first;
}

/// One metric row of `GET /analytics/summary`.
class SummaryMetric {
  const SummaryMetric({
    required this.metricType,
    required this.count,
    required this.avg,
    required this.min,
    required this.max,
    required this.last,
    this.coverage,
    this.trend,
  });

  factory SummaryMetric.fromJson(Map<String, Object?> json) {
    return SummaryMetric(
      metricType: json['metric_type'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
      avg: (json['avg'] as num?)?.toDouble(),
      min: (json['min'] as num?)?.toDouble(),
      max: (json['max'] as num?)?.toDouble(),
      last: json['last'] as String? ?? '',
      coverage: json['coverage'] is Map<String, Object?>
          ? AnalyticsCoverage.fromJson(
              json['coverage']! as Map<String, Object?>,
            )
          : null,
      trend: json['trend'] is Map<String, Object?>
          ? TrendResult.fromJson(json['trend']! as Map<String, Object?>)
          : null,
    );
  }

  final String metricType;
  final int count;
  final double? avg;
  final double? min;
  final double? max;
  final String last;
  final AnalyticsCoverage? coverage;
  final TrendResult? trend;
}

/// `GET /analytics/summary` response body.
class SummaryResponse {
  const SummaryResponse({
    required this.recordCount,
    required this.metrics,
    required this.generatedAt,
  });

  factory SummaryResponse.fromJson(Map<String, Object?> json) {
    return SummaryResponse(
      recordCount: (json['record_count'] as num?)?.toInt() ?? 0,
      metrics:
          (json['metrics'] as List<Object?>?)
              ?.whereType<Map<String, Object?>>()
              .map(SummaryMetric.fromJson)
              .toList() ??
          const <SummaryMetric>[],
      generatedAt: json['generated_at'] as String? ?? '',
    );
  }

  final int recordCount;
  final List<SummaryMetric> metrics;
  final String generatedAt;
}
