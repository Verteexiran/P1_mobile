import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The session tokens. Both live in platform secure storage
/// (Keystore/Keychain) and nowhere else.
abstract class TokenStore {
  /// Returns the stored access token, or null when signed out.
  Future<String?> readAccess();

  /// Returns the stored refresh token, or null when signed out.
  Future<String?> readRefresh();

  /// Saves a token pair. Refresh rotation means the new refresh token must
  /// be persisted immediately, before any other request goes out.
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  });

  /// Drops both tokens, for example after the refresh itself fails.
  Future<void> clear();
}

/// [TokenStore] backed by `flutter_secure_storage`.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _accessKey = 'access_token';
  static const String _refreshKey = 'refresh_token';

  @override
  Future<String?> readAccess() => _storage.read(key: _accessKey);

  @override
  Future<String?> readRefresh() => _storage.read(key: _refreshKey);

  @override
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    // The refresh token rotates on every refresh and must be saved immediately
    // to maintain token rotation consistency. Writing it first ensures that if
    // an error occurs, the previous refresh token is preserved rather than
    // leaving an inconsistent state with a new access token and old refresh token.
    await _storage.write(key: _refreshKey, value: refreshToken);
    await _storage.write(key: _accessKey, value: accessToken);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}

/// In-memory [TokenStore] for tests. Never used in the running app.
class InMemoryTokenStore implements TokenStore {
  String? _access;
  String? _refresh;

  @override
  Future<String?> readAccess() async => _access;

  @override
  Future<String?> readRefresh() async => _refresh;

  @override
  Future<void> save({
    required String accessToken,
    required String refreshToken,
  }) async {
    _access = accessToken;
    _refresh = refreshToken;
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}
