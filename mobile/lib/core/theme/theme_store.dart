import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the light/dark choice stands.
///
/// The preference is a plain local setting, not a secret. It lives in
/// `flutter_secure_storage` only because that is the single local
/// persistence the app has (same rule as [OnboardingStore]): the value is
/// `'light'` or `'dark'`. Absent means "follow the system".
abstract class ThemeStore {
  Future<String?> read();
  Future<void> save(String value);
  Future<void> clear();
}

/// [ThemeStore] backed by platform secure storage.
class SecureThemeStore implements ThemeStore {
  SecureThemeStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String key = 'theme_preference';

  @override
  Future<String?> read() => _storage.read(key: key);

  @override
  Future<void> save(String value) => _storage.write(key: key, value: value);

  @override
  Future<void> clear() => _storage.delete(key: key);
}

/// In-memory [ThemeStore] for tests. Never used in the running app.
class InMemoryThemeStore implements ThemeStore {
  String? _value;

  /// Test seam: preset without going through storage.
  // ignore: use_setters_to_change_properties
  void setSync(String? value) => _value = value;

  String? get value => _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> save(String value) async {
    _value = value;
  }

  @override
  Future<void> clear() async {
    _value = null;
  }
}

/// The app's theme preference store. Overridden in tests with
/// [InMemoryThemeStore].
final Provider<ThemeStore> themeStoreProvider = Provider<ThemeStore>(
  (Ref ref) => SecureThemeStore(),
);
