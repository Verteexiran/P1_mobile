/// F07: thin bindings over [ApiClient] for the three frozen analytics
/// endpoints (docs/api/analytics.md). Every call returns an [ApiResult] and
/// never throws; identity rides on the bearer token — no user_id is ever
/// sent, and unknown JSON keys are ignored by the DTOs.
library;

import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/features/analytics/analytics_dtos.dart';

/// The frozen `/analytics` surface the dashboard and insights tabs render.
class AnalyticsRepository {
  const AnalyticsRepository({required this.client});

  final ApiClient client;

  /// `GET /analytics/readiness/latest` — deterministic snapshot.
  /// 404 means the account has no records at all: the caller shows the
  /// "no readiness yet" state, never an error toast.
  Future<ApiResult<ReadinessSnapshot>> latestReadiness() async {
    final ApiResult<Map<String, Object?>> result = await client.getJson(
      '/analytics/readiness/latest',
    );
    return result.map(ReadinessSnapshot.fromJson);
  }

  /// `GET /analytics/trends` — bucketed aggregates for one metric.
  /// [days] is the look-back window (1–365, contract bound). An explicit
  /// [start]/[end] calendar range replaces `days` (both required together;
  /// each boundary is the YYYY-MM-DD the backend documents, `start`
  /// inclusive, `end` exclusive in day-window terms).
  Future<ApiResult<TrendsResponse>> trends({
    required String metricType,
    int days = 30,
    String granularity = 'day',
    String? start,
    String? end,
  }) async {
    final int safeDays = days.clamp(1, 365);
    final Map<String, String> query = <String, String>{
      'metric_type': metricType,
      'granularity': granularity,
    };
    if (start != null && end != null) {
      query['start'] = start;
      query['end'] = end;
    } else {
      query['days'] = safeDays.toString();
    }
    final Uri uri = Uri(path: '/analytics/trends', queryParameters: query);
    final ApiResult<Map<String, Object?>> result = await client.getJson(
      uri.toString(),
    );
    return result.map(TrendsResponse.fromJson);
  }

  /// `GET /analytics/summary` — windowed aggregates for the dashboard
  /// header. [startUtc] is inclusive and [endUtc] exclusive (frozen A3).
  Future<ApiResult<SummaryResponse>> summary({
    required DateTime startUtc,
    required DateTime endUtc,
  }) async {
    final Uri uri = Uri(
      path: '/analytics/summary',
      queryParameters: <String, String>{
        'start': startUtc.toUtc().toIso8601String(),
        'end': endUtc.toUtc().toIso8601String(),
      },
    );
    final ApiResult<Map<String, Object?>> result = await client.getJson(
      uri.toString(),
    );
    return result.map(SummaryResponse.fromJson);
  }
}
