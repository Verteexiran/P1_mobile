import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/dtos.dart';
import 'package:test_p1/core/network/token_store.dart';

import 'fake_adapter.dart';

/// Builds a client whose transport is scripted by [adapter].
ApiClient scriptedClient({
  required FakeAdapter adapter,
  TokenStore? tokens,
  void Function()? onSignedOut,
}) {
  final Dio dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api/v1'));
  dio.httpClientAdapter = adapter;
  return ApiClient(
    tokenStore: tokens ?? InMemoryTokenStore(),
    dio: dio,
    baseUrl: 'http://127.0.0.1:8000/api/v1',
    onSignedOut: onSignedOut,
  );
}

/// One frozen error envelope with a fixed request id.
Map<String, Object?> envelope(
  String code, {
  String requestId = 'req-1',
  List<Map<String, String>> details = const <Map<String, String>>[],
}) {
  return <String, Object?>{
    'error': <String, Object?>{
      'code': code,
      'message': 'English message never shown.',
      'request_id': requestId,
      'details': details,
    },
  };
}

/// One rotated token pair.
Map<String, Object?> tokenPair({
  String access = 'new-access',
  String refresh = 'new-refresh',
}) {
  return <String, Object?>{
    'access_token': access,
    'refresh_token': refresh,
    'token_type': 'bearer',
    'expires_in': 900,
    'refresh_expires_in': 2592000,
  };
}

int _statusFor(String code) {
  return switch (code) {
    'validation_error' => 422,
    'unauthorized' => 401,
    'forbidden' => 403,
    'not_found' => 404,
    'conflict' => 409,
    'rate_limited' => 429,
    'internal_error' => 500,
    _ => 500,
  };
}

void main() {
  group('ApiClient success', () {
    test('parses health, tracks request id, sends no auth header', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/health', (RequestOptions options) {
        return const FakeReply(
          statusCode: 200,
          json: <String, Object?>{
            'status': 'ok',
            'app': 'Test-P1',
            'environment': 'development',
          },
          headers: <String, List<String>>{
            'X-Request-ID': <String>['rid-health'],
          },
        );
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<HealthDto> result = await client.getHealth();

      expect(result, isA<ApiOk<HealthDto>>());
      final ApiOk<HealthDto> ok = result as ApiOk<HealthDto>;
      expect(ok.data.status, 'ok');
      expect(ok.data.app, 'Test-P1');
      expect(ok.requestId, 'rid-health');
      expect(client.lastRequestId, 'rid-health');
      expect(adapter.calls.single.bearer, isNull);
    });

    test('parses ready', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/ready', (RequestOptions options) {
        return const FakeReply(
          statusCode: 200,
          json: <String, Object?>{'status': 'ok', 'database': 'ok'},
        );
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<ReadyDto> result = await client.getReady();

      expect(result, isA<ApiOk<ReadyDto>>());
      expect((result as ApiOk<ReadyDto>).data.database, 'ok');
    });

    test('public probes send no bearer even when signed in', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/health', (RequestOptions options) {
        return const FakeReply(
          statusCode: 200,
          json: <String, Object?>{
            'status': 'ok',
            'app': 'Test-P1',
            'environment': 'development',
          },
        );
      });
      final InMemoryTokenStore tokens = InMemoryTokenStore();
      await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
      final ApiClient client = scriptedClient(adapter: adapter, tokens: tokens);
      addTearDown(client.close);

      await client.getHealth();

      expect(adapter.calls.single.bearer, isNull);
    });

    group('ApiClient refresh', () {
      test('401 refreshes once, saves rotated tokens, retries', () async {
        final FakeAdapter adapter = FakeAdapter();
        int healthCalls = 0;
        adapter.on('GET', '/health', (RequestOptions options) {
          healthCalls++;
          if (healthCalls == 1) {
            return FakeReply(
              statusCode: 401,
              json: envelope('unauthorized', requestId: 'rid-old'),
              headers: <String, List<String>>{
                'X-Request-ID': <String>['rid-old'],
              },
            );
          }
          return const FakeReply(
            statusCode: 200,
            json: <String, Object?>{
              'status': 'ok',
              'app': 'Test-P1',
              'environment': 'development',
            },
            headers: <String, List<String>>{
              'X-Request-ID': <String>['rid-new'],
            },
          );
        });
        adapter.on('POST', '/auth/refresh', (RequestOptions options) {
          return FakeReply(statusCode: 200, json: tokenPair());
        });
        final InMemoryTokenStore tokens = InMemoryTokenStore();
        await tokens.save(
          accessToken: 'old-access',
          refreshToken: 'old-refresh',
        );
        final ApiClient client = scriptedClient(
          adapter: adapter,
          tokens: tokens,
        );
        addTearDown(client.close);

        final ApiResult<HealthDto> result = await client.getHealth();

        expect(result, isA<ApiOk<HealthDto>>());
        expect(adapter.count('POST', '/auth/refresh'), 1);
        expect(await tokens.readAccess(), 'new-access');
        expect(await tokens.readRefresh(), 'new-refresh');
        expect(client.lastRequestId, 'rid-new');
        final RecordedCall refreshCall = adapter.calls.firstWhere(
          (RecordedCall call) => call.key == 'POST /auth/refresh',
        );
        expect(
          (refreshCall.body as Map<String, Object?>)['refresh_token'],
          'old-refresh',
        );
      });

      test('refresh failure clears the session and emits signed out', () async {
        final FakeAdapter adapter = FakeAdapter();
        adapter.on('GET', '/health', (RequestOptions options) {
          return FakeReply(statusCode: 401, json: envelope('unauthorized'));
        });
        adapter.on('POST', '/auth/refresh', (RequestOptions options) {
          return FakeReply(
            statusCode: 401,
            json: envelope('unauthorized', requestId: 'rid-refresh'),
          );
        });
        final InMemoryTokenStore tokens = InMemoryTokenStore();
        await tokens.save(
          accessToken: 'old-access',
          refreshToken: 'old-refresh',
        );
        bool signedOut = false;
        final ApiClient client = scriptedClient(
          adapter: adapter,
          tokens: tokens,
          onSignedOut: () => signedOut = true,
        );
        addTearDown(client.close);

        final ApiResult<HealthDto> result = await client.getHealth();

        expect(result, isA<ApiErr<HealthDto>>());
        expect(
          (result as ApiErr<HealthDto>).failure,
          isA<UnauthorizedFailure>(),
        );
        expect(await tokens.readAccess(), isNull);
        expect(await tokens.readRefresh(), isNull);
        expect(signedOut, isTrue);
        expect(adapter.count('POST', '/auth/refresh'), 1);
      });
    });

    group('ApiClient parallel refresh', () {
      test('parallel 401s share exactly one refresh', () async {
        final FakeAdapter adapter = FakeAdapter();
        int refreshCalls = 0;
        // The five initial probes are all rejected; every replay that follows
        // the one shared refresh succeeds. Probes are public and never carry
        // a bearer, so the reply can only be keyed on the call count.
        int healthCalls = 0;
        adapter.on('GET', '/health', (RequestOptions options) {
          healthCalls++;
          if (healthCalls <= 5) {
            return FakeReply(statusCode: 401, json: envelope('unauthorized'));
          }
          return const FakeReply(
            statusCode: 200,
            json: <String, Object?>{
              'status': 'ok',
              'app': 'Test-P1',
              'environment': 'development',
            },
          );
        });
        adapter.on('POST', '/auth/refresh', (RequestOptions options) async {
          refreshCalls++;
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return FakeReply(statusCode: 200, json: tokenPair());
        });
        final InMemoryTokenStore tokens = InMemoryTokenStore();
        await tokens.save(
          accessToken: 'old-access',
          refreshToken: 'old-refresh',
        );
        final ApiClient client = scriptedClient(
          adapter: adapter,
          tokens: tokens,
        );
        addTearDown(client.close);

        final List<Future<ApiResult<HealthDto>>> flights =
            <Future<ApiResult<HealthDto>>>[
              for (int i = 0; i < 5; i++) client.getHealth(),
            ];
        final List<ApiResult<HealthDto>> results = await Future.wait(flights);

        expect(refreshCalls, 1);
        for (final ApiResult<HealthDto> result in results) {
          expect(result, isA<ApiOk<HealthDto>>());
        }
        expect(await tokens.readRefresh(), 'new-refresh');
      });
    });

    group('ApiClient error mapping', () {
      test('each envelope code maps to the right failure', () async {
        const Map<String, Type> codes = <String, Type>{
          'validation_error': ValidationFailure,
          'unauthorized': UnauthorizedFailure,
          'forbidden': ForbiddenFailure,
          'not_found': NotFoundFailure,
          'conflict': ConflictFailure,
          'rate_limited': RateLimitedFailure,
          'internal_error': ServerFailure,
        };
        for (final MapEntry<String, Type> entry in codes.entries) {
          final FakeAdapter adapter = FakeAdapter();
          adapter.on('GET', '/ready', (RequestOptions options) {
            return FakeReply(
              statusCode: _statusFor(entry.key),
              json: envelope(
                entry.key,
                details: entry.key == 'validation_error'
                    ? <Map<String, String>>[
                        <String, String>{
                          'field': 'email',
                          'message': 'English detail never shown.',
                        },
                      ]
                    : const <Map<String, String>>[],
              ),
            );
          });
          final ApiClient client = scriptedClient(adapter: adapter);
          addTearDown(client.close);

          final ApiResult<ReadyDto> result = await client.getReady();

          expect(result, isA<ApiErr<ReadyDto>>(), reason: entry.key);
          final AppFailure failure = (result as ApiErr<ReadyDto>).failure;
          expect(failure.runtimeType, entry.value, reason: entry.key);
          expect(failure.requestId, 'req-1', reason: entry.key);
          if (entry.key == 'validation_error') {
            expect(failure.fieldErrors, <String>['email']);
          }
        }
      });

      test('429 respects Retry-After', () async {
        final FakeAdapter adapter = FakeAdapter();
        adapter.on('GET', '/ready', (RequestOptions options) {
          return FakeReply(
            statusCode: 429,
            json: envelope('rate_limited'),
            headers: <String, List<String>>{
              'Retry-After': <String>['45'],
            },
          );
        });
        final ApiClient client = scriptedClient(adapter: adapter);
        addTearDown(client.close);

        final ApiResult<ReadyDto> result = await client.getReady();

        expect(result, isA<ApiErr<ReadyDto>>());
        final AppFailure failure = (result as ApiErr<ReadyDto>).failure;
        expect(failure, isA<RateLimitedFailure>());
        expect(failure.retryAfterSeconds, 45);
      });

      test('no network response maps to a network failure', () async {
        final FakeAdapter adapter = FakeAdapter();
        adapter.setFallback((RequestOptions options) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        });
        final ApiClient client = scriptedClient(adapter: adapter);
        addTearDown(client.close);

        final ApiResult<HealthDto> result = await client.getHealth();

        expect(result, isA<ApiErr<HealthDto>>());
        expect((result as ApiErr<HealthDto>).failure, isA<NetworkFailure>());
      });
    });

    group('DTOs', () {
      test('ignore unknown JSON keys', () {
        final HealthDto health = HealthDto.fromJson(<String, Object?>{
          'status': 'ok',
          'app': 'Test-P1',
          'environment': 'development',
          'new_backend_field': 'ignored',
        });
        expect(health.status, 'ok');
        expect(health.toJson(), isNot(contains('new_backend_field')));

        final ReadyDto ready = ReadyDto.fromJson(<String, Object?>{
          'status': 'ok',
          'database': 'ok',
          'extra': 1,
        });
        expect(ready.database, 'ok');

        final TokenPairDto pair = TokenPairDto.fromJson(<String, Object?>{
          'access_token': 'a',
          'refresh_token': 'r',
          'token_type': 'bearer',
          'expires_in': 900,
          'refresh_expires_in': 2592000,
          'rotated_extra': true,
        });
        expect(pair.accessToken, 'a');
        expect(pair.refreshToken, 'r');
        expect(pair.expiresIn, 900);
      });
    });
  });
}
