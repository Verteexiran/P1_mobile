/// F09: thin bindings over [ApiClient] for the three frozen reports
/// endpoints (docs/api/reports.md). Every call returns an [ApiResult] and
/// never throws; identity rides on the bearer token — no user_id is ever
/// sent, and unknown JSON keys are ignored by the DTOs. Report bodies are
/// never logged.
library;

import 'package:test_p1/core/features/reports/report_dtos.dart';
import 'package:test_p1/core/network/api_client.dart';

/// The frozen `/reports` surface the reports tab renders.
class ReportsRepository {
  const ReportsRepository({required this.client});

  final ApiClient client;

  /// `POST /reports` — requests (or regenerates) one report per key.
  ///
  /// [key] is one of [ReportKeys] sent verbatim. [title] is optional
  /// (max 200, defaults to the key server-side). [start]/[end] are
  /// `YYYY-MM-DD` and travel together (custom range only).
  Future<ApiResult<ReportMetadataDto>> requestReport({
    required String key,
    String? title,
    String? start,
    String? end,
  }) async {
    final Map<String, Object?> body = <String, Object?>{'key': key};
    if (title != null && title.isNotEmpty) body['title'] = title;
    if (start != null && end != null) {
      body['params'] = <String, Object?>{'start': start, 'end': end};
    }
    final ApiResult<Map<String, Object?>> result = await client.postJson(
      '/reports',
      data: body,
    );
    return result.map(ReportMetadataDto.fromJson);
  }

  /// `GET /reports` — paginated metadata without bodies.
  Future<ApiResult<ReportListDto>> list({
    int limit = 50,
    int offset = 0,
  }) async {
    final int safeLimit = limit.clamp(1, 500);
    final int safeOffset = offset < 0 ? 0 : offset;
    final Uri uri = Uri(
      path: '/reports',
      queryParameters: <String, String>{
        'limit': safeLimit.toString(),
        'offset': safeOffset.toString(),
      },
    );
    final ApiResult<Map<String, Object?>> result = await client.getJson(
      uri.toString(),
    );
    return result.map(ReportListDto.fromJson);
  }

  /// `GET /reports/{id}` — full report including the Markdown body.
  /// 404 means an unknown id or another user's report.
  Future<ApiResult<ReportReadDto>> getOne(int id) async {
    final ApiResult<Map<String, Object?>> result = await client.getJson(
      '/reports/$id',
    );
    return result.map(ReportReadDto.fromJson);
  }
}
