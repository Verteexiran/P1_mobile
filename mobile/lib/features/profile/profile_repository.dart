import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/core/network/providers.dart';

/// The frozen profile operations the app may call (docs/api/profile.md).
///
/// PATCH is the partial-update verb: [updateProfile] sends only the fields
/// the caller puts in [fields] - unchanged fields are simply absent, an
/// explicit `null` clears a field, and an empty map is never sent (the
/// backend answers `422` for an empty body). PUT is an identical alias on
/// the server; the app uses PATCH only.
///
/// The body never carries identity: the bearer token is the only identity
/// (ADR-0002), so `user_id` must never appear in [fields].
abstract class ProfileRepository {
  /// `GET /profile` -> 200 ProfileRead (provisioned empty on first read).
  Future<ApiResult<ProfileDto>> getProfile();

  /// `PATCH /profile` -> 200 ProfileRead with only [fields] changed.
  Future<ApiResult<ProfileDto>> updateProfile(Map<String, Object?> fields);
}

/// [ProfileRepository] over the frozen backend, via the single safe
/// [ApiClient] entry point (bearer, refresh-once, error envelope parsing).
class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._client);

  final ApiClient _client;

  @override
  Future<ApiResult<ProfileDto>> getProfile() {
    return _parse(_client.getJson('/profile'), ProfileDto.fromJson);
  }

  @override
  Future<ApiResult<ProfileDto>> updateProfile(Map<String, Object?> fields) {
    return _parse(
      _client.patchJson('/profile', data: fields),
      ProfileDto.fromJson,
    );
  }

  static Future<ApiResult<T>> _parse<T>(
    Future<ApiResult<Map<String, Object?>>> result,
    T Function(Map<String, Object?> json) fromJson,
  ) {
    return result.then((ApiResult<Map<String, Object?>> value) {
      return value.map(fromJson);
    });
  }
}

/// The app's profile backend. Overridden in tests with a fake repository.
final Provider<ProfileRepository> profileRepositoryProvider =
    Provider<ProfileRepository>((Ref ref) {
      return ApiProfileRepository(ref.watch(apiClientProvider));
    });
