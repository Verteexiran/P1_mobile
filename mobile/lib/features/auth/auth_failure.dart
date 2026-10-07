import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/features/auth/social_auth_provider.dart';
import 'package:test_p1/l10n/gen/app_localizations.dart';

/// Which auth operation produced a failure.
///
/// The same HTTP code means different things per endpoint: a 401 from
/// verify is a wrong code, a 401 from login is a wrong password, a 409
/// from signup means "already registered" but from resend means "account
/// already verified". The Farsi wording follows the endpoint.
enum AuthEndpoint { signUp, verify, resend, login, social, changePassword }

/// The user-facing category of an auth failure.
enum AuthFailureKind {
  /// The social SDK is not configured yet (local, never a server error).
  notConfigured,

  /// Login 401: unknown identifier, wrong password, or unverified account.
  invalidCredentials,

  /// Verify 401: wrong, expired, used or locked-out code - one message,
  /// deliberately giving no signal which (docs/security/authentication.md).
  wrongCode,

  /// 429: back off; [AuthFailure.retryAfterSeconds] says how long.
  rateLimited,

  /// Signup 409: the identifier is already registered.
  conflict,

  /// Resend 409: the account is already verified.
  alreadyVerified,

  /// Resend 404: no pending account for this identifier.
  notFound,

  /// Social 409: an account with this email exists - sign in with the
  /// password instead (the server refuses to auto-link, ADR-0008).
  socialConflict,

  /// 422: the request itself was invalid.
  validation,

  /// Everything else: the sealed [AppFailure]'s own Farsi message.
  other,
}

/// An auth failure ready for the UI: a category plus the structured data
/// the Farsi sentence needs. The raw English backend text is never kept
/// or shown (rules 5) - only the code, field names and retry seconds.
class AuthFailure {
  const AuthFailure._(
    this.kind, {
    this.provider,
    this.retryAfterSeconds,
    this.cause,
    this.fieldErrors = const <String>[],
  });

  /// Maps a backend failure from [endpoint] to the right category.
  factory AuthFailure.from(
    AppFailure failure, {
    required AuthEndpoint endpoint,
  }) {
    return switch (failure) {
      RateLimitedFailure(:final int? retryAfterSeconds) => AuthFailure._(
        AuthFailureKind.rateLimited,
        retryAfterSeconds: retryAfterSeconds,
        cause: failure,
      ),
      ConflictFailure() => AuthFailure._(
        endpoint == AuthEndpoint.social
            ? AuthFailureKind.socialConflict
            : endpoint == AuthEndpoint.resend
            ? AuthFailureKind.alreadyVerified
            : AuthFailureKind.conflict,
        cause: failure,
      ),
      NotFoundFailure() => AuthFailure._(
        AuthFailureKind.notFound,
        cause: failure,
      ),
      UnauthorizedFailure() => AuthFailure._(
        endpoint == AuthEndpoint.verify
            ? AuthFailureKind.wrongCode
            : AuthFailureKind.invalidCredentials,
        cause: failure,
      ),
      ValidationFailure(:final List<String> fieldErrors) => AuthFailure._(
        AuthFailureKind.validation,
        cause: failure,
        fieldErrors: fieldErrors,
      ),
      _ => AuthFailure._(AuthFailureKind.other, cause: failure),
    };
  }

  /// Local outcome: the social SDK has not been configured yet.
  factory AuthFailure.socialNotConfigured(SocialProviderKind provider) {
    return AuthFailure._(AuthFailureKind.notConfigured, provider: provider);
  }

  /// Local guard: the form failed client-side validation before any call.
  factory AuthFailure.validation({
    List<String> fieldErrors = const <String>[],
  }) {
    return AuthFailure._(AuthFailureKind.validation, fieldErrors: fieldErrors);
  }

  final AuthFailureKind kind;

  /// Set for [AuthFailureKind.notConfigured] (which provider is missing).
  final SocialProviderKind? provider;

  /// Seconds from `Retry-After` on 429, when the backend sent one.
  final int? retryAfterSeconds;

  /// The original sealed failure, kept for transport-level Farsi messages.
  final AppFailure? cause;

  /// `details[].field` names from a 422 (values are English server text
  /// and are dropped - rules 5).
  final List<String> fieldErrors;

  /// The Farsi sentence for this failure. Never raw backend text.
  String message(AppLocalizations l10n) {
    return switch (kind) {
      AuthFailureKind.notConfigured => l10n.authErrorSocialNotConfigured(
        _providerName(l10n),
      ),
      AuthFailureKind.invalidCredentials => l10n.authErrorInvalidCredentials,
      AuthFailureKind.wrongCode => l10n.authErrorWrongCode,
      AuthFailureKind.rateLimited =>
        _retryAfterSeconds != null
            ? l10n.authErrorRateLimited(
                PersianNumbers.digits(_retryAfterSeconds!),
              )
            : l10n.authErrorRateLimitedNow,
      AuthFailureKind.conflict => l10n.authErrorConflict,
      AuthFailureKind.alreadyVerified => l10n.authErrorAlreadyVerified,
      AuthFailureKind.notFound => l10n.authErrorNotFound,
      AuthFailureKind.socialConflict => l10n.authErrorSocialConflict,
      AuthFailureKind.validation => l10n.errorValidation,
      AuthFailureKind.other => cause?.message(l10n) ?? l10n.errorUnknown,
    };
  }

  int? get _retryAfterSeconds => retryAfterSeconds;

  String _providerName(AppLocalizations l10n) => switch (provider) {
    SocialProviderKind.apple => l10n.authApple,
    SocialProviderKind.google => l10n.authGoogle,
    _ => l10n.authGoogle,
  };

  @override
  String toString() => 'AuthFailure(${kind.name})';
}
