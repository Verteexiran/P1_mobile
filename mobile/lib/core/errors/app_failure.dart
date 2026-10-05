import 'package:test_p1/l10n/gen/app_localizations.dart';

/// Failure of a call the app makes, expressed in the app's own vocabulary.
///
/// The backend envelope is `{error:{code,message,request_id,details}}`
/// (ADR-0001). `code` is machine-readable and comes from a fixed set of
/// nine values; `message` is English text that must never be shown to the
/// user. Only [code] is kept, plus the request id for support.
class AppFailure implements Exception {
  const AppFailure({
    required this.code,
    this.requestId,
    this.statusCode,
    this.fieldErrors = const <String>[],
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
