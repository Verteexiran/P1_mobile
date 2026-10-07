import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/auth_dtos.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/features/auth/auth_repository.dart';

import 'fake_adapter.dart';

/// Builds a client whose transport is scripted by [adapter] (F02 seam).
ApiClient scriptedClient({required FakeAdapter adapter, TokenStore? tokens}) {
  final Dio dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api/v1'));
  dio.httpClientAdapter = adapter;
  return ApiClient(
    tokenStore: tokens ?? InMemoryTokenStore(),
    dio: dio,
    baseUrl: 'http://127.0.0.1:8000/api/v1',
  );
}

/// One frozen error envelope with a fixed request id.
Map<String, Object?> envelope(String code, {String requestId = 'req-1'}) {
  return <String, Object?>{
    'error': <String, Object?>{
      'code': code,
      'message': 'English message never shown.',
      'request_id': requestId,
    },
  };
}

/// A complete `SessionResponse` (login/verify/social success).
Map<String, Object?> sessionJson() {
  return <String, Object?>{
    'user': <String, Object?>{
      'id': 7,
      'email': 'sara@example.com',
      'phone': '',
      'display_name': 'Sara',
    },
    'tokens': <String, Object?>{
      'access_token': 'fresh-access',
      'refresh_token': 'fresh-refresh',
      'token_type': 'bearer',
      'expires_in': 900,
      'refresh_expires_in': 2592000,
    },
    'unknown_extra': 'ignored',
  };
}

/// A complete `SignupResponse` (201, code sent, never the code itself).
Map<String, Object?> signupJson() {
  return <String, Object?>{
    'status': 'pending_verification',
    'user': <String, Object?>{
      'id': 7,
      'email': 'sara@example.com',
      'phone': '',
      'display_name': 'Sara',
    },
    'verification': <String, Object?>{
      'channel': 'email',
      'target': 'sara@example.com',
      'expires_in_seconds': 300,
    },
    'unknown_extra': true,
  };
}

void main() {
  group('ApiAuthRepository exact request lines', () {
    late FakeAdapter adapter;
    late ApiClient client;
    late ApiAuthRepository repo;

    setUp(() {
      adapter = FakeAdapter();
      client = scriptedClient(adapter: adapter);
      repo = ApiAuthRepository(client);
    });

    tearDown(() => client.close());

    test(
      'signUp posts {email,password} to /auth/signup with no bearer',
      () async {
        adapter.on('POST', '/auth/signup', (RequestOptions options) {
          return const FakeReply(statusCode: 201, json: <String, Object?>{});
        });
        // A stored token must still not leak onto this public endpoint.
        final InMemoryTokenStore seeded = InMemoryTokenStore();
        await seeded.save(accessToken: 'a', refreshToken: 'r');
        client.close();
        client = scriptedClient(adapter: adapter, tokens: seeded);
        repo = ApiAuthRepository(client);

        final ApiResult<SignupResponseDto> result = await repo.signUp(
          identifier: const AuthIdentifier.email('sara@example.com'),
          password: 'SuperSecret1',
        );

        expect(result, isA<ApiOk<SignupResponseDto>>());
        final RecordedCall call = adapter.calls.single;
        expect(call.path, '/auth/signup');
        expect(call.method, 'POST');
        expect(call.body, <String, Object?>{
          'email': 'sara@example.com',
          'password': 'SuperSecret1',
        });
        expect(call.bearer, isNull);
      },
    );

    test('signUp with a phone posts the phone key only (XOR rule)', () async {
      adapter.on('POST', '/auth/signup', (RequestOptions options) {
        return const FakeReply(statusCode: 201, json: <String, Object?>{});
      });

      await repo.signUp(
        identifier: const AuthIdentifier.phone('+989121234567'),
        password: 'SuperSecret1',
      );

      final Map<String, Object?> body =
          adapter.calls.single.body as Map<String, Object?>;
      expect(body.keys, <String>['phone', 'password']);
    });

    test('verify posts {identifier,code} to /auth/verify', () async {
      adapter.on('POST', '/auth/verify', (RequestOptions options) {
        return const FakeReply(statusCode: 200, json: <String, Object?>{});
      });

      await repo.verify(
        identifier: const AuthIdentifier.email('sara@example.com'),
        code: '123456',
      );

      final RecordedCall call = adapter.calls.single;
      expect(call.path, '/auth/verify');
      expect(call.body, <String, Object?>{
        'email': 'sara@example.com',
        'code': '123456',
      });
      expect(call.bearer, isNull);
    });

    test(
      'resendCode posts the identifier alone to /auth/verify/resend',
      () async {
        adapter.on('POST', '/auth/verify/resend', (RequestOptions options) {
          return const FakeReply(statusCode: 200, json: <String, Object?>{});
        });

        await repo.resendCode(
          identifier: const AuthIdentifier.phone('+989121234567'),
        );

        final RecordedCall call = adapter.calls.single;
        expect(call.path, '/auth/verify/resend');
        expect(call.body, <String, Object?>{'phone': '+989121234567'});
      },
    );

    test('login posts {identifier,password} to /auth/login', () async {
      adapter.on('POST', '/auth/login', (RequestOptions options) {
        return const FakeReply(statusCode: 200, json: <String, Object?>{});
      });

      await repo.login(
        identifier: const AuthIdentifier.email('sara@example.com'),
        password: 'SuperSecret1',
      );

      final RecordedCall call = adapter.calls.single;
      expect(call.path, '/auth/login');
      expect(call.body, <String, Object?>{
        'email': 'sara@example.com',
        'password': 'SuperSecret1',
      });
      expect(call.bearer, isNull);
    });

    test('login 200 parses the session with its tokens', () async {
      adapter.on('POST', '/auth/login', (RequestOptions options) {
        return FakeReply(statusCode: 200, json: sessionJson());
      });

      final ApiResult<SessionResponseDto> result = await repo.login(
        identifier: const AuthIdentifier.email('sara@example.com'),
        password: 'SuperSecret1',
      );

      final SessionResponseDto data =
          (result as ApiOk<SessionResponseDto>).data;
      expect(data.user.id, 7);
      expect(data.tokens.accessToken, 'fresh-access');
      expect(data.tokens.refreshToken, 'fresh-refresh');
      expect(data.tokens.expiresIn, 900);
    });

    test('socialLogin posts {provider,id_token} to /auth/social', () async {
      adapter.on('POST', '/auth/social', (RequestOptions options) {
        return const FakeReply(statusCode: 200, json: <String, Object?>{});
      });

      await repo.socialLogin(provider: 'google', idToken: 'raw-id-token');

      final RecordedCall call = adapter.calls.single;
      expect(call.path, '/auth/social');
      expect(call.body, <String, Object?>{
        'provider': 'google',
        'id_token': 'raw-id-token',
      });
      expect(call.bearer, isNull);
    });
  });

  group('DTO fromJson tolerance (additive backend changes)', () {
    test('SignupResponse ignores unknown keys and nested extras', () {
      final SignupResponseDto dto = SignupResponseDto.fromJson(signupJson());

      expect(dto.status, 'pending_verification');
      expect(dto.user.id, 7);
      expect(dto.user.email, 'sara@example.com');
      expect(dto.user.displayName, 'Sara');
      expect(dto.verification.channel, 'email');
      expect(dto.verification.target, 'sara@example.com');
      expect(dto.verification.expiresInSeconds, 300);
    });

    test('SessionResponse tolerates a num id and missing optional fields', () {
      final SessionResponseDto dto = SessionResponseDto.fromJson(
        <String, Object?>{
          'user': <String, Object?>{'id': 7.0},
          'tokens': <String, Object?>{'access_token': 'a'},
          'brand_new_field': <Object?>[1, 2],
        },
      );

      expect(dto.user.id, 7);
      expect(dto.user.email, '');
      expect(dto.user.displayName, '');
      expect(dto.tokens.accessToken, 'a');
      expect(dto.tokens.refreshToken, '');
      expect(dto.tokens.tokenType, 'bearer');
    });

    test('null user/verification blocks fall back to empty maps', () {
      final SignupResponseDto dto = SignupResponseDto.fromJson(
        <String, Object?>{'status': 'pending_verification', 'user': null},
      );

      expect(dto.user.id, 0);
      expect(dto.verification.channel, '');
      expect(dto.verification.expiresInSeconds, 0);
    });
  });

  group('error envelope parsing', () {
    late FakeAdapter adapter;
    late ApiAuthRepository repo;

    setUp(() {
      adapter = FakeAdapter();
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);
      repo = ApiAuthRepository(client);
    });

    test('signup 409 arrives as ConflictFailure with the request id', () async {
      adapter.on('POST', '/auth/signup', (RequestOptions options) {
        return FakeReply(
          statusCode: 409,
          json: envelope('conflict', requestId: 'rid-409'),
        );
      });

      final ApiResult<SignupResponseDto> result = await repo.signUp(
        identifier: const AuthIdentifier.email('sara@example.com'),
        password: 'SuperSecret1',
      );

      final ApiErr<SignupResponseDto> err = result as ApiErr<SignupResponseDto>;
      expect(err.failure, isA<ConflictFailure>());
      expect(err.failure.statusCode, 409);
      expect(err.failure.requestId, 'rid-409');
      // The failure keeps only the machine code, never the English message.
      expect(err.failure.code, 'conflict');
    });

    test('login 401 arrives as UnauthorizedFailure', () async {
      adapter.on('POST', '/auth/login', (RequestOptions options) {
        return FakeReply(statusCode: 401, json: envelope('unauthorized'));
      });

      final ApiResult<SessionResponseDto> result = await repo.login(
        identifier: const AuthIdentifier.email('sara@example.com'),
        password: 'wrong-password',
      );

      expect(result, isA<ApiErr<SessionResponseDto>>());
      expect(
        (result as ApiErr<SessionResponseDto>).failure,
        isA<UnauthorizedFailure>(),
      );
    });

    test('verify 429 keeps Retry-After seconds', () async {
      adapter.on('POST', '/auth/verify', (RequestOptions options) {
        return FakeReply(
          statusCode: 429,
          json: envelope('rate_limited'),
          headers: <String, List<String>>{
            'Retry-After': <String>['7'],
          },
        );
      });

      final ApiResult<SessionResponseDto> result = await repo.verify(
        identifier: const AuthIdentifier.email('sara@example.com'),
        code: '123456',
      );

      final RateLimitedFailure failure =
          (result as ApiErr<SessionResponseDto>).failure as RateLimitedFailure;
      expect(failure.retryAfterSeconds, 7);
      expect(failure.statusCode, 429);
    });
  });
}
