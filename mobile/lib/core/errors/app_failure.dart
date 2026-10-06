import 'package:test_p1/l10n/gen/app_localizations.dart';

/// Failure of a call the app makes, expressed in the app's own vocabulary.
///
/// The backend envelope is `{error:{code,message,request_id,details}}`
/// (ADR-0001). `code` is machine-readable and comes from a fixed set of
/// nine values; `message` is English text that must never be shown to the
/// user. Only [code] is kept, plus the request id for support.
///
/// Sealed: every failure is one of the nine subtypes below, so callers can
/// switch exhaustively. Unknown backend codes collapse to [UnknownFailure],
/// so a new backend code can never crash or blank the UI. The raw English
/// `message` is never stored or shown.
sealed class AppFailure implements Exception {
  const AppFailure({
    required this.code,
    this.requestId,
    this.statusCode,
    this.fieldErrors = const <String>[],
    this.retryAfterSeconds,
  });

  /// A backend `error.code` from ADR-0001, or one of the [AppErrorCode]
  /// values for failures that never reached the server.
  final String code;

  /// `error.request_id`, kept for support. Never displayed.
  final String? requestId;

  /// HTTP status, when there was a response.
  final int? statusCode;

  /// Field names from `error.details`. Values are never carried: they are
  /// English server text.
  final List<String> fieldErrors;

  /// Seconds from the `Retry-After` response header on `rate_limited`.
  /// Null when the header was absent or unparsable.
  final int? retryAfterSeconds;

  /// Unknown codes collapse to [AppErrorCode.unknown] so a new backend
  /// code can never crash or blank the UI.
  String get resolvedCode =>
      AppErrorCode.isKnown(code) ? code : AppErrorCode.unknown;

  /// The Farsi message for this failure. Never the raw backend text.
  String message(AppLocalizations l10n) => switch (resolvedCode) {
    AppErrorCode.network => l10n.errorNetwork,
    AppErrorCode.timeout => l10n.errorTimeout,
    AppErrorCode.offline => l10n.errorOffline,
    AppErrorCode.validationError => l10n.errorValidation,
    AppErrorCode.unauthorized => l10n.errorUnauthorized,
    AppErrorCode.forbidden => l10n.errorForbidden,
    AppErrorCode.notFound => l10n.errorNotFound,
    AppErrorCode.conflict => l10n.errorConflict,
    AppErrorCode.rateLimited => l10n.errorRateLimited,
    AppErrorCode.internalError => l10n.errorServer,
    _ => l10n.errorUnknown,
  };

  @override
  String toString() => 'AppFailure($code, status: $statusCode)';

  /// Builds the matching subtype for a backend [code].
  factory AppFailure.fromCode(
    String code, {
    String? requestId,
    int? statusCode,
    List<String> fieldErrors = const <String>[],
    int? retryAfterSeconds,
  }) {
    return switch (code) {
      AppErrorCode.validationError => ValidationFailure(
        requestId: requestId,
        statusCode: statusCode,
        fieldErrors: fieldErrors,
      ),
      AppErrorCode.unauthorized => UnauthorizedFailure(
        requestId: requestId,
        statusCode: statusCode,
        fieldErrors: fieldErrors,
      ),
      AppErrorCode.forbidden => ForbiddenFailure(
        requestId: requestId,
        statusCode: statusCode,
        fieldErrors: fieldErrors,
      ),
      AppErrorCode.notFound => NotFoundFailure(
        requestId: requestId,
        statusCode: statusCode,
        fieldErrors: fieldErrors,
      ),
      AppErrorCode.conflict => ConflictFailure(
        requestId: requestId,
        statusCode: statusCode,
        fieldErrors: fieldErrors,
      ),
      AppErrorCode.rateLimited => RateLimitedFailure(
        requestId: requestId,
        statusCode: statusCode,
        fieldErrors: fieldErrors,
        retryAfterSeconds: retryAfterSeconds,
      ),
      AppErrorCode.internalError => ServerFailure(
        requestId: requestId,
        statusCode: statusCode,
        fieldErrors: fieldErrors,
      ),
      AppErrorCode.network || AppErrorCode.timeout || AppErrorCode.offline =>
        NetworkFailure(requestId: requestId, statusCode: statusCode),
      _ => UnknownFailure(
        requestId: requestId,
        statusCode: statusCode,
        fieldErrors: fieldErrors,
      ),
    };
  }

  /// Parses the backend error envelope into the matching subtype.
  factory AppFailure.fromEnvelope({
    required Object? body,
    required int? statusCode,
    Map<String, String> headers = const <String, String>{},
  }) {
    final int? retryAfter = _parseRetryAfter(headers);
    final Map<String, Object?>? error = _errorObject(body);
    if (error == null) {
      return _fromStatus(statusCode, retryAfterSeconds: retryAfter);
    }
    final Object? rawCode = error['code'];
    final Object? rawId = error['request_id'];
    final String? requestId = rawId is String ? rawId : null;
    final List<String> fields = _fieldNames(error['details']);
    if (rawCode is! String || rawCode.isEmpty) {
      return _fromStatus(
        statusCode,
        requestId: requestId,
        retryAfterSeconds: retryAfter,
      );
    }
    return AppFailure.fromCode(
      rawCode,
      requestId: requestId,
      statusCode: statusCode,
      fieldErrors: fields,
      retryAfterSeconds: retryAfter,
    );
  }

  /// Falls back to the HTTP status when the body carries no envelope.
  static AppFailure _fromStatus(
    int? statusCode, {
    String? requestId,
    int? retryAfterSeconds,
  }) {
    return switch (statusCode) {
      null => NetworkFailure(requestId: requestId),
      400 ||
      422 => ValidationFailure(requestId: requestId, statusCode: statusCode),
      401 => UnauthorizedFailure(requestId: requestId, statusCode: statusCode),
      403 => ForbiddenFailure(requestId: requestId, statusCode: statusCode),
      404 => NotFoundFailure(requestId: requestId, statusCode: statusCode),
      409 => ConflictFailure(requestId: requestId, statusCode: statusCode),
      429 => RateLimitedFailure(
        requestId: requestId,
        statusCode: statusCode,
        retryAfterSeconds: retryAfterSeconds,
      ),
      >= 500 => ServerFailure(requestId: requestId, statusCode: statusCode),
      _ => UnknownFailure(requestId: requestId, statusCode: statusCode),
    };
  }

  /// Reads `error` out of `{error: {...}}`, or null when absent.
  static Map<String, Object?>? _errorObject(Object? body) {
    if (body is! Map) return null;
    final Object? error = body['error'];
    if (error is! Map) return null;
    final Map<String, Object?> out = <String, Object?>{};
    for (final MapEntry<Object?, Object?> entry in error.entries) {
      out[entry.key.toString()] = entry.value;
    }
    return out;
  }

  /// Collects `details[].field` names. Detail messages are dropped.
  static List<String> _fieldNames(Object? details) {
    if (details is! List) return const <String>[];
    final List<String> fields = <String>[];
    for (final Object? item in details) {
      if (item is Map) {
        final Object? field = item['field'];
        if (field is String && field.isNotEmpty) fields.add(field);
      }
    }
    return fields;
  }

  /// Reads `Retry-After` delay seconds case-insensitively.
  static int? _parseRetryAfter(Map<String, String> headers) {
    for (final MapEntry<String, String> entry in headers.entries) {
      if (entry.key.toLowerCase() == 'retry-after') {
        final int? seconds = int.tryParse(entry.value.trim());
        if (seconds != null && seconds >= 0) return seconds;
        return null;
      }
    }
    return null;
  }
}

/// The known failure codes: the nine backend codes plus the two transport
/// failures that happen before the backend is reached.
abstract final class AppErrorCode {
  const AppErrorCode._();

  /// No usable response: connection refused, DNS failure, airplane mode.
  static const String network = 'network';

  /// The request took too long.
  static const String timeout = 'timeout';

  /// Known to be offline before a request is attempted.
  static const String offline = 'offline';

  static const String validationError = 'validation_error';
  static const String unauthorized = 'unauthorized';
  static const String forbidden = 'forbidden';
  static const String notFound = 'not_found';
  static const String methodNotAllowed = 'method_not_allowed';
  static const String conflict = 'conflict';
  static const String rateLimited = 'rate_limited';
  static const String internalError = 'internal_error';
  static const String notImplemented = 'not_implemented';

  /// Fallback for any code this client does not know.
  static const String unknown = 'unknown';

  static const Set<String> known = <String>{
    network,
    timeout,
    offline,
    validationError,
    unauthorized,
    forbidden,
    notFound,
    methodNotAllowed,
    conflict,
    rateLimited,
    internalError,
    notImplemented,
  };

  static bool isKnown(String code) => known.contains(code);
}

/// The request was rejected by validation. Reads `details[].field`.
final class ValidationFailure extends AppFailure {
  const ValidationFailure({
    super.requestId,
    super.statusCode,
    super.fieldErrors = const <String>[],
  }) : super(code: AppErrorCode.validationError);
}

/// The session is missing or expired. Refresh once, then re-login.
final class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure({
    super.requestId,
    super.statusCode,
    super.fieldErrors = const <String>[],
  }) : super(code: AppErrorCode.unauthorized);
}

/// Authenticated but not allowed. Do not retry.
final class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure({
    super.requestId,
    super.statusCode,
    super.fieldErrors = const <String>[],
  }) : super(code: AppErrorCode.forbidden);
}

/// The resource is gone or belongs to someone else.
final class NotFoundFailure extends AppFailure {
  const NotFoundFailure({
    super.requestId,
    super.statusCode,
    super.fieldErrors = const <String>[],
  }) : super(code: AppErrorCode.notFound);
}

/// Duplicate or conflicting write. Refetch instead of retrying blindly.
final class ConflictFailure extends AppFailure {
  const ConflictFailure({
    super.requestId,
    super.statusCode,
    super.fieldErrors = const <String>[],
  }) : super(code: AppErrorCode.conflict);
}

/// Too many attempts. Back off; [AppFailure.retryAfterSeconds] says how long.
final class RateLimitedFailure extends AppFailure {
  const RateLimitedFailure({
    super.requestId,
    super.statusCode,
    super.fieldErrors = const <String>[],
    super.retryAfterSeconds,
  }) : super(code: AppErrorCode.rateLimited);
}

/// The server failed. Retry with backoff and report the request id.
final class ServerFailure extends AppFailure {
  const ServerFailure({
    super.requestId,
    super.statusCode,
    super.fieldErrors = const <String>[],
  }) : super(code: AppErrorCode.internalError);
}

/// The call never reached the server: no connection, timeout, offline.
/// The [code] keeps which transport failure it was so the Farsi message
/// matches (`network`, `timeout` or `offline`).
final class NetworkFailure extends AppFailure {
  const NetworkFailure({
    super.requestId,
    super.statusCode,
    super.code = AppErrorCode.network,
  });
}

/// The request took too long. A distinct type so callers can distinguish
/// timeouts from refusals; the message is the timeout one.
final class NetworkFailureTimeout extends NetworkFailure {
  const NetworkFailureTimeout({super.requestId, super.statusCode})
    : super(code: AppErrorCode.timeout);
}

/// Anything unrecognized, including retired backend codes. Never blank.
final class UnknownFailure extends AppFailure {
  const UnknownFailure({
    super.requestId,
    super.statusCode,
    super.fieldErrors = const <String>[],
  }) : super(code: AppErrorCode.unknown);
}
