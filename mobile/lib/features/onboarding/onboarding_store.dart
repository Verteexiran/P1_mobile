import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the "first-login tour" stands.
///
/// The flag is a plain local preference, not a secret. It lives in
/// `flutter_secure_storage` only because that is the single local
/// persistence the app has until a local-database task arrives (rules:
/// no new packages unless named). The value is `'1'` when done.
abstract class OnboardingStore {
  Future<bool> isCompleted();
  Future<void> setCompleted();
}

/// [OnboardingStore] backed by platform secure storage.
class SecureOnboardingStore implements OnboardingStore {
  SecureOnboardingStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _key = 'onboarding_completed';

  @override
  Future<bool> isCompleted() async {
    final String? value = await _storage.read(key: _key);
    return value == '1';
  }

  @override
  Future<void> setCompleted() async {
    await _storage.write(key: _key, value: '1');
  }
}

/// In-memory [OnboardingStore] for tests. Never used in the running app.
class InMemoryOnboardingStore implements OnboardingStore {
  bool _completed = false;

  /// Test seam: preset the flag without going through storage.
  // ignore: use_setters_to_change_properties
  void setCompletedSync(bool value) => _completed = value;

  bool get completed => _completed;

  @override
  Future<bool> isCompleted() async => _completed;

  @override
  Future<void> setCompleted() async {
    _completed = true;
  }
}

/// The app's onboarding flag. Overridden in tests with
/// [InMemoryOnboardingStore].
final Provider<OnboardingStore> onboardingStoreProvider =
    Provider<OnboardingStore>((Ref ref) => SecureOnboardingStore());
