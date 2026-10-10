import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/ai/ai_dtos.dart';
import 'package:test_p1/core/features/ai/ai_repository.dart';
import 'package:test_p1/core/network/api_client.dart';

import 'auth_repository_test.dart' show envelope, scriptedClient;
import 'fake_adapter.dart';

/// F08 repository tests over the scripted F02 transport.
void main() {
  Map<String, Object?> statusJson({required bool available}) {
    return <String, Object?>{
      'available': available,
      'provider': null,
      'model': null,
      'capabilities': <Object?>['chat'],
      'limits': <String, Object?>{
        'max_message_chars': 4000,
        'max_messages_per_day': 100,
        'max_conversation_messages': 200,
      },
      'brand_new_key': 'ignored',
    };
  }

  Map<String, Object?> messageJson({int conversationId = 9}) {
    return <String, Object?>{
      'conversation_id': conversationId,
      'message': <String, Object?>{
        'id': 42,
        'role': 'assistant',
        'content': 'reply text',
        'created_at': '2026-10-03T10:30:00Z',
      },
      'finish_reason': 'stop',
    };
  }

  group('AiRepository status', () {
    test('parses available + limits, ignores unknown keys', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/ai/status', (RequestOptions options) {
        return FakeReply(statusCode: 200, json: statusJson(available: true));
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<AiStatusDto> result = await AiRepository(client: client)
          .status();

      final AiStatusDto dto = (result as ApiOk<AiStatusDto>).data;
      expect(dto.available, isTrue);
      expect(dto.capabilities, <String>['chat']);
      expect(dto.limits.maxMessageChars, 4000);
    });

    test('unavailable status parses as unavailable', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/ai/status', (RequestOptions options) {
        return FakeReply(statusCode: 200, json: statusJson(available: false));
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<AiStatusDto> result = await AiRepository(client: client)
          .status();

      expect((result as ApiOk<AiStatusDto>).data.available, isFalse);
    });
  });

  group('AiRepository messages', () {
    test('first send posts null conversation_id', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('POST', '/ai/messages', (RequestOptions options) {
        return FakeReply(statusCode: 200, json: messageJson());
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<AiMessageResponseDto> result = await AiRepository(
        client: client,
      ).sendMessage(conversationId: null, message: 'hello');

      expect((result as ApiOk<AiMessageResponseDto>).data.conversationId, 9);
      final RecordedCall call = adapter.calls.single;
      expect((call.body as Map)['conversation_id'], isNull);
      expect((call.body as Map)['message'], 'hello');
      expect(call.body, isNot(contains('user_id')));
    });

    test('429 arrives as RateLimitedFailure with Retry-After', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('POST', '/ai/messages', (RequestOptions options) {
        return FakeReply(
          statusCode: 429,
          json: envelope('rate_limited'),
          headers: <String, List<String>>{
            'Retry-After': <String>['30'],
          },
        );
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<AiMessageResponseDto> result = await AiRepository(
        client: client,
      ).sendMessage(conversationId: 9, message: 'hello');

      final RateLimitedFailure failure =
          (result as ApiErr<AiMessageResponseDto>).failure
              as RateLimitedFailure;
      expect(failure.retryAfterSeconds, 30);
      expect(failure.statusCode, 429);
    });

    test('404 arrives as NotFoundFailure', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('POST', '/ai/messages', (RequestOptions options) {
        return FakeReply(statusCode: 404, json: envelope('not_found'));
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<AiMessageResponseDto> result = await AiRepository(
        client: client,
      ).sendMessage(conversationId: 77, message: 'hello');

      expect(
        (result as ApiErr<AiMessageResponseDto>).failure,
        isA<NotFoundFailure>(),
      );
    });

    test('422 arrives as ValidationFailure', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('POST', '/ai/messages', (RequestOptions options) {
        return FakeReply(statusCode: 422, json: envelope('validation_error'));
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<AiMessageResponseDto> result = await AiRepository(
        client: client,
      ).sendMessage(conversationId: null, message: 'x');

      expect(
        (result as ApiErr<AiMessageResponseDto>).failure,
        isA<ValidationFailure>(),
      );
    });
  });
}
