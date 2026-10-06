/// Network configuration for the app.
///
/// The base URL comes from `--dart-define=API_BASE_URL` so each environment
/// (local backend, emulator, Wi-Fi device) can point at its own host without
/// a code change. The default works with `adb reverse tcp:8000 tcp:8000` on
/// a real phone plugged in over USB.
class ApiConfig {
  const ApiConfig._();

  /// Base URL of the frozen v1 backend, without a trailing slash.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api/v1',
  );

  /// Header echoed by the backend on every response for support correlation.
  static const String requestIdHeader = 'X-Request-ID';

  /// Header carrying the retry delay in seconds on `429 rate_limited`.
  static const String retryAfterHeader = 'Retry-After';
}
