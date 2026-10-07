import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/auth_dtos.dart';
import 'package:test_p1/core/network/providers.dart';

/// The frozen auth operations the app may call (docs/api/auth.md).
///
/// Only the request/response shapes from the contract are used - never an
/// invented field, never `user_id` (identity comes from the token only).
///
/// `POST /auth/refresh` is deliberately absent: token refresh lives in
/// `ApiClient` (task F02) where the 401-retry lock keeps parallel callers
/// on a single rotation. Change password has no screen yet (task F04);
/// the repository method ships here because the repository is the task.
abstract class AuthRepository {
  /// `POST /auth/signup` -> 201 SignupResponse (code sent, never returned).
  Future<ApiResult<SignupResponseDto>> signUp({
    required AuthIdentifier identifier,
    required String password,
  });

  /// `POST /auth/verify` -> 200 SessionResponse.
  Future<ApiResult<SessionResponseDto>> verify({
    required AuthIdentifier identifier,
    required String code,
  });

  /// `POST /auth/verify/resend` -> 200 VerificationChallenge.
  Future<ApiResult<VerificationChallengeDto>> resendCode({
    required AuthIdentifier identifier,
  });

  /// `POST /auth/login` -> 200 SessionResponse.
  Future<ApiResult<SessionResponseDto>> login({
    required AuthIdentifier identifier,
    required String password,
  });

  /// `POST /auth/social` -> 200 SessionResponse (Google/Apple id token).
  Future<ApiResult<SessionResponseDto>> socialLogin({
    required String provider,
    required String idToken,
  });

  /// `POST /auth/logout` -> 200 OkResponse (revokes this session).
  Future<ApiResult<OkResponseDto>> logout();

  /// `POST /auth/password/change` -> 200 OkResponse (screen arrives F04).
  Future<ApiResult<OkResponseDto>> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}

/// [AuthRepository] over the frozen backend, via the single safe
/// [ApiClient] entry point (bearer, refresh-once, error envelope parsing).
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client);

  final ApiClient _client;

  @override
  Future<ApiResult<SignupResponseDto>> signUp({
    required AuthIdentifier identifier,
    required String password,
  }) {
    return _parse(
      _client.postJson(
        '/auth/signup',
        data: <String, Object?>{
          identifier.field: identifier.value,
          'password': password,
        },
        noAuth: true,
      ),
      SignupResponseDto.fromJson,
    );
  }

  @override
  Future<ApiResult<SessionResponseDto>> verify({
    required AuthIdentifier identifier,
    required String code,
  }) {
    return _parse(
      _client.postJson(
        '/auth/verify',
        data: <String, Object?>{
          identifier.field: identifier.value,
          'code': code,
        },
        noAuth: true,
      ),
      SessionResponseDto.fromJson,
    );
  }

  @override
  Future<ApiResult<VerificationChallengeDto>> resendCode({
    required AuthIdentifier identifier,
  }) {
    return _parse(
      _client.postJson(
        '/auth/verify/resend',
        data: <String, Object?>{identifier.field: identifier.value},
        noAuth: true,
      ),
      VerificationChallengeDto.fromJson,
    );
  }

  @override
  Future<ApiResult<SessionResponseDto>> login({
    required AuthIdentifier identifier,
    required String password,
  }) {
    return _parse(
      _client.postJson(
        '/auth/login',
        data: <String, Object?>{
          identifier.field: identifier.value,
          'password': password,
        },
        noAuth: true,
      ),
      SessionResponseDto.fromJson,
    );
  }

  @override
  Future<ApiResult<SessionResponseDto>> socialLogin({
    required String provider,
    required String idToken,
  }) {
    return _parse(
      _client.postJson(
        '/auth/social',
        data: <String, Object?>{'provider': provider, 'id_token': idToken},
        noAuth: true,
      ),
      SessionResponseDto.fromJson,
    );
  }

  @override
  Future<ApiResult<OkResponseDto>> logout() {
    // Protected: the bearer identifies the session to revoke. No noAuth -
    // an expired access token must refresh once and replay first.
    return _parse(_client.postJson('/auth/logout'), OkResponseDto.fromJson);
  }

  @override
  Future<ApiResult<OkResponseDto>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _parse(
      _client.postJson(
        '/auth/password/change',
        data: <String, Object?>{
          'current_password': currentPassword,
          'new_password': newPassword,
        },
      ),
      OkResponseDto.fromJson,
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

/// The app's auth backend. Overridden in tests with a fake repository.
final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((Ref ref) {
      return ApiAuthRepository(ref.watch(apiClientProvider));
    });
