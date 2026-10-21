/// F06: the sync API the engine calls. Thin bindings over [ApiClient];
/// every call returns an [ApiResult] (never throws), so the engine can
/// decide what a 401/422/500 means without touching Dio.
library;

import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/sync_dtos.dart';

/// The frozen REST surface the F06 worker talks to (docs/api/sync.md).
class SyncRepository {
  const SyncRepository({required this.client});

  final ApiClient client;

  /// `GET /sync/status` — `maxBatchSize` and the per-source upload
  /// watermarks. `null` watermark means the app has never uploaded yet.
  Future<ApiResult<SyncStatusResponse>> getStatus() async {
    final ApiResult<Map<String, Object?>> result = await client.getJson(
      '/sync/status',
    );
    return result.map(SyncStatusResponse.fromJson);
  }

  /// `POST /sync/upload` — explicit bounded batch. The bearer token is
  /// attached by [ApiClient]; a 401 refreshes once and replays before this
  /// result resolves. Never throws.
  Future<ApiResult<SyncUploadResponse>> upload(
    SyncUploadRequest request,
  ) async {
    final ApiResult<Map<String, Object?>> result = await client.postJson(
      '/sync/upload',
      data: request.toJson(),
    );
    return result.map(SyncUploadResponse.fromJson);
  }

  /// `GET /sync/changes` — incremental download using a *download* cursor
  /// (opaque string from a previous changes response, or empty/omitted on
  /// the first pull). `since` must never be an upload watermark.
  Future<ApiResult<SyncChangesResponse>> changes({
    String? since,
    int limit = 200,
  }) async {
    final String query = Uri(
      path: '/sync/changes',
      queryParameters: <String, String>{
        'since': since ?? '',
        'limit': limit.toString(),
      },
    ).toString();
    final ApiResult<Map<String, Object?>> result = await client.getJson(query);
    return result.map(SyncChangesResponse.fromJson);
  }
}
