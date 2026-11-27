import 'package:flutter/foundation.dart' show kReleaseMode;

const String _configuredApiBaseUrl = String.fromEnvironment('API_BASE_URL');
const bool _isProductBuild = bool.fromEnvironment('dart.vm.product');
const _releaseApiBaseUrlGuard = _ReleaseApiBaseUrlGuard();

class _ReleaseApiBaseUrlGuard {
  const _ReleaseApiBaseUrlGuard()
    : assert(
        !_isProductBuild || _configuredApiBaseUrl != '',
        'Release builds require --dart-define=API_BASE_URL=https://your-api.example.com/api/v1',
      );

  String validate(String value, {required bool requireHttps}) =>
      _validateBaseUrl(value, requireHttps: requireHttps);
}

/// Network configuration for the app.
///
/// The base URL comes from `--dart-define=API_BASE_URL` so each environment
/// (local backend, emulator, Wi-Fi device) can point at its own host without
/// a code change. Debug builds default to the local backend through
/// `adb reverse tcp:8000 tcp:8000`; release builds require an HTTPS URL.
class ApiConfig {
  const ApiConfig._();

  /// Base URL of the frozen v1 backend, without a trailing slash.
  static final String baseUrl = _releaseApiBaseUrlGuard.validate(
    _configuredApiBaseUrl.isEmpty && !kReleaseMode
        ? 'http://127.0.0.1:8000/api/v1'
        : _configuredApiBaseUrl,
    requireHttps: kReleaseMode,
  );

  /// Header echoed by the backend on every response for support correlation.
  static const String requestIdHeader = 'X-Request-ID';

  /// Header carrying the retry delay in seconds on `429 rate_limited`.
  static const String retryAfterHeader = 'Retry-After';
}

String _validateBaseUrl(String value, {required bool requireHttps}) {
  final uri = Uri.tryParse(value);
  if (uri == null ||
      !uri.hasScheme ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      (requireHttps && uri.scheme != 'https')) {
    final requirement = requireHttps
        ? 'an absolute HTTPS URL'
        : 'an absolute HTTP(S) URL';
    throw StateError('Invalid API_BASE_URL: expected $requirement.');
  }
  return value;
}
