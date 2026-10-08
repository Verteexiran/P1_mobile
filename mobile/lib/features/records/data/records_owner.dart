import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Owner scoping for local rows.
///
/// The contract never sends `user_id` (ADR-0002); locally the app still
/// scopes every row by an opaque `owner_key` taken from the cached
/// `ProfileRead.user_id` after login. The value is an opaque string here,
/// never sent anywhere, only used in `WHERE owner_key = ?`.
abstract class RecordsOwnerStore {
  Future<String?> readOwner();
  Future<void> setOwner(String ownerKey);
  Future<void> clear();
}

class SecureRecordsOwnerStore implements RecordsOwnerStore {
  SecureRecordsOwnerStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  static const String key = 'records_owner_key';

  @override
  Future<String?> readOwner() => _storage.read(key: key);

  @override
  Future<void> setOwner(String ownerKey) =>
      _storage.write(key: key, value: ownerKey);

  @override
  Future<void> clear() => _storage.delete(key: key);
}

class InMemoryRecordsOwnerStore implements RecordsOwnerStore {
  String? _owner;
  @override
  Future<String?> readOwner() async => _owner;
  @override
  Future<void> setOwner(String ownerKey) async => _owner = ownerKey;
  @override
  Future<void> clear() async => _owner = null;
}

final Provider<RecordsOwnerStore> recordsOwnerStoreProvider =
    Provider<RecordsOwnerStore>((Ref ref) => SecureRecordsOwnerStore());
