import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_config.dart';
import 'package:test_p1/core/network/dtos.dart';
import 'package:test_p1/core/network/token_store.dart';

/// Outcome of one backend call: either data or a sealed [AppFailure].
sealed class ApiResult<T> {
  const ApiResult();

  /// Maps the data of an [ApiOk], passing an [ApiErr] through untouched.
  ApiResult<R> map<R>(R Function(T data) convert) {
    return switch (this) {
      ApiOk<T>(:final T data, :final String? requestId) => ApiOk<R>(
        data: convert(data),
        requestId: requestId,
      ),
      ApiErr<T>(:final AppFailure failure) => ApiErr<R>(failure: failure),
    };
  }
}

/// The call succeeded. [requestId] is the last `X-Request-ID` seen.
final class ApiOk<T> extends ApiResult<T> {
  const ApiOk({required this.data, this.requestId});

  final T data;
  final String? requestId;
}

/// The call failed. The Farsi message comes from `failure.message(l10n)`.
final class ApiErr<T> extends ApiResult<T> {
  const ApiErr({required this.failure});

  final AppFailure failure;
}

/// The single, safe way the app talks to the backend.
///
/// Attaches the bearer token, parses the frozen error envelope into
/// [AppFailure], and refreshes the session once on a 401 before replaying
/// the original request. Parallel 401s share one `POST /auth/refresh`
/// through a lock, and the rotated refresh token is saved before any
/// waiter replays. When the refresh itself fails, the session is cleared
/// and every waiter receives [UnauthorizedFailure].
class ApiClient {
  ApiClient({
    required TokenStore tokenStore,
    Dio? dio,
    String? baseUrl,
    this._onSignedOut,
  }) : _tokens = tokenStore,
       _dio = dio ?? Dio() {
    final Dio client = _dio;
    client.options.baseUrl = baseUrl ?? ApiConfig.baseUrl;
    client.options.connectTimeout = _timeout;
    client.options.receiveTimeout = _timeout;
    client.options.sendTimeout = _timeout;
    client.options.responseType = ResponseType.json;
    client.options.headers['Accept'] = 'application/json';
    client.interceptors.add(_AuthInterceptor(this));
  }

  static const Duration _timeout = Duration(seconds: 15);

  final TokenStore _tokens;
  final Dio _dio;
  final void Function()? _onSignedOut;

  /// The in-flight refresh shared by parallel 401s. Null when idle.
  Future<bool>? _refreshFuture;

  /// Last `X-Request-ID` seen on a response, for support correlation.
  String? lastRequestId;

  /// Exposed for tests that install a fake adapter.
  @visibleForTesting
  Dio get dioForTest => _dio;

  /// Closes the underlying Dio client. Providers call this on dispose.
  void close() => _dio.close();

  /// `GET /health` liveness probe (public, no token needed).
  Future<ApiResult<HealthDto>> getHealth() async {
    final ApiResult<Map<String, Object?>> result = await _getMap('/health');
    return result.map(HealthDto.fromJson);
  }

  /// `GET /ready` system health probe (public, no token needed).
  Future<ApiResult<ReadyDto>> getReady() async {
    final ApiResult<Map<String, Object?>> result = await _getMap('/ready');
    return result.map(ReadyDto.fromJson);
  }

  /// GETs [path] with the bearer attached and decodes the body into a
  /// string map (e.g. `GET /profile`, task F04).
  Future<ApiResult<Map<String, Object?>>> getJson(String path) async {
    return _getMap(path);
  }

  /// PATCHes [data] as JSON and decodes the body into a string map
  /// (e.g. `PATCH /profile`, task F04).
  ///
  /// PATCH is the contract's partial-update verb: only the fields in
  /// [data] change on the server; an explicit `null` clears a field.
  Future<ApiResult<Map<String, Object?>>> patchJson(
    String path, {
    Object? data,
  }) async {
    try {
      final Response<dynamic> response = await _dio.patch(
        path,
        data: data,
        options: Options(extra: <String, Object?>{'f02_no_auth': false}),
      );
      _rememberRequestId(response);
      return ApiOk(data: _stringMap(response.data), requestId: lastRequestId);
    } on DioException catch (error) {
      return ApiErr(failure: await _failureOf(error));
    }
  }

  Future<ApiResult<Map<String, Object?>>> _getMap(String path) async {
    try {
      final Response<dynamic> response = await _dio.get(path);
      _rememberRequestId(response);
      return ApiOk(data: _stringMap(response.data), requestId: lastRequestId);
    } on DioException catch (error) {
      return ApiErr(failure: await _failureOf(error));
    }
  }

  /// POSTs [data] as JSON and decodes the body into a string map.
  ///
  /// Pass [noAuth] for the public auth endpoints (`/auth/signup`,
  /// `/auth/verify`, `/auth/login`, ...): the bearer header is skipped so
  /// a missing or expired token never shadows the real backend error.
  Future<ApiResult<Map<String, Object?>>> postJson(
    String path, {
    Object? data,
    bool noAuth = false,
  }) async {
    try {
      final Response<dynamic> response = await _dio.post(
        path,
        data: data,
        options: Options(extra: <String, Object?>{'f02_no_auth': noAuth}),
      );
      _rememberRequestId(response);
      return ApiOk(data: _stringMap(response.data), requestId: lastRequestId);
    } on DioException catch (error) {
      return ApiErr(failure: await _failureOf(error));
    }
  }

  /// Reads the bearer token for the interceptor.
  Future<String?> _accessToken() => _tokens.readAccess();

  /// Handles a 401: refreshes once (shared across parallel calls), then
  /// reports whether the caller should replay its request.
  Future<bool> _refreshAndRetry(DioException error) async {
    final RequestOptions request = error.requestOptions;
    if (_isRefreshCall(request)) return false;
    if ((request.extra['f02_retried'] as bool?) ?? false) return false;
    final bool refreshed = await _refreshOnce();
    if (!refreshed) return false;
    request.extra['f02_retried'] = true;
    return true;
  }

  /// Runs one refresh shared by every parallel 401.
  Future<bool> _refreshOnce() {
    final Future<bool>? inFlight = _refreshFuture;
    if (inFlight != null) return inFlight;
    final Future<bool> future = _doRefresh();
    _refreshFuture = future;
    future.whenComplete(() {
      if (identical(_refreshFuture, future)) _refreshFuture = null;
    });
    return future;
  }

  /// Exchanges the stored refresh token for a fresh pair.
  Future<bool> _doRefresh() async {
    final String? refresh = await _tokens.readRefresh();
    if (refresh == null || refresh.isEmpty) {
      await _signOut();
      return false;
    }
    try {
      final Response<dynamic> response = await _dio.post(
        '/auth/refresh',
        data: <String, Object?>{'refresh_token': refresh},
        options: Options(extra: <String, Object?>{'f02_no_auth': true}),
      );
      _rememberRequestId(response);
      final TokenPairDto pair = TokenPairDto.fromJson(
        _stringMap(response.data),
      );
      if (pair.accessToken.isEmpty || pair.refreshToken.isEmpty) {
        await _signOut();
        return false;
      }
      await _tokens.save(
        accessToken: pair.accessToken,
        refreshToken: pair.refreshToken,
      );
      return true;
    } on DioException {
      await _signOut();
      return false;
    }
  }

  /// Clears the session and notifies the app. Never throws.
  Future<void> _signOut() async {
    try {
      await _tokens.clear();
    } catch (_) {
      // Clearing must never break error handling.
    }
    _onSignedOut?.call();
  }

  /// Maps a [DioException] to the matching [AppFailure].
  Future<AppFailure> _failureOf(DioException error) async {
    _rememberRequestId(error.response);
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const NetworkFailureTimeout();
    }
    final Response<dynamic>? response = error.response;
    if (response == null) return const NetworkFailure();
    return AppFailure.fromEnvelope(
      body: response.data,
      statusCode: response.statusCode,
      headers: _headerMap(response.headers),
    );
  }

  void _rememberRequestId(Response<dynamic>? response) {
    if (response == null) return;
    final List<String>? values = response.headers[ApiConfig.requestIdHeader];
    if (values != null && values.isNotEmpty && values.first.isNotEmpty) {
      lastRequestId = values.first;
    }
  }

  static Map<String, String> _headerMap(Headers headers) {
    final Map<String, String> out = <String, String>{};
    headers.forEach((String name, List<String> values) {
      if (values.isNotEmpty) out[name.toLowerCase()] = values.first;
    });
    return out;
  }

  static bool _isRefreshCall(RequestOptions request) {
    return request.path.endsWith('/auth/refresh');
  }

  static Map<String, Object?> _stringMap(Object? body) {
    if (body is! Map) return <String, Object?>{};
    final Map<String, Object?> out = <String, Object?>{};
    for (final MapEntry<dynamic, dynamic> entry in body.entries) {
      out[entry.key.toString()] = entry.value;
    }
    return out;
  }
}

/// Adds `Authorization: Bearer <access>` and retries once after refresh.
///
/// Skips the bearer header for the refresh call itself and for public
/// probes (`/health`, `/ready`), which carry no token by contract.
class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._client);

  final ApiClient _client;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_skipAuth(options)) {
      final String? access = await _client._accessToken();
      if (access != null && access.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $access';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response?.statusCode == 401) {
      final bool retry = await _client._refreshAndRetry(err);
      if (retry) {
        try {
          final Response<dynamic> replayed = await _client._dio.fetch(
            err.requestOptions,
          );
          _client._rememberRequestId(replayed);
          handler.resolve(replayed);
          return;
        } on DioException catch (replayError) {
          handler.next(replayError);
          return;
        }
      }
    }
    handler.next(err);
  }

  static bool _skipAuth(RequestOptions options) {
    if ((options.extra['f02_no_auth'] as bool?) ?? false) return true;
    return options.path == '/health' || options.path == '/ready';
  }
}
