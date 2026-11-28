import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/ai/ai_providers.dart';
import 'package:test_p1/core/features/ai/ai_repository.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/features/ai/ai_controller.dart';

import 'fake_adapter.dart';

/// Builds a controller whose transport is scripted by [adapter].
ProviderContainer scriptedAi({required FakeAdapter adapter}) {
  final Dio dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api/v1'));
  dio.httpClientAdapter = adapter;
  final ApiClient client = ApiClient(
    tokenStore: InMemoryTokenStore(),
    dio: dio,
    baseUrl: 'http://127.0.0.1:8000/api/v1',
  );
  addTearDown(client.close);
  final ProviderContainer container = ProviderContainer(
    overrides: <Override>[
      aiRepositoryProvider.overrideWithValue(AiRepository(client: client)),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Map<String, Object?> statusJson({required bool available}) {
  return <String, Object?>{
    'available': available,
    'provider': null,
    'model': null,
    'capabilities': <Object?>['chat'],
    'limits': <String, Object?>{
      'max_message_chars': 50,
      'max_messages_per_day': 100,
      'max_conversation_messages': 200,
    },
  };
}

Map<String, Object?> messageJson({int conversationId = 9}) {
  return <String, Object?>{
    'conversation_id': conversationId,
    'message': <String, Object?>{
      'id': 42,
      'role': 'assistant',
      'content': 'assistant reply',
      'created_at': '2026-10-03T10:30:00Z',
    },
    'finish_reason': 'stop',
  };
}

Map<String, Object?> envelope(String code) {
  return <String, Object?>{
    'error': <String, Object?>{
      'code': code,
      'message': 'English message never shown.',
      'request_id': 'req-1',
    },
  };
}

void main() {
  unavailableTests();
  sendTests();
}

void unavailableTests() {
  test('unavailable status keeps the unavailable gate', () async {
    final FakeAdapter adapter = FakeAdapter();
    adapter.on(
      'GET',
      '/ai/status',
      (RequestOptions options) =>
          FakeReply(statusCode: 200, json: statusJson(available: false)),
    );
    final ProviderContainer container = scriptedAi(adapter: adapter);

    await container.read(aiChatControllerProvider.notifier).loadStatus();

    final AiChatState state = container.read(aiChatControllerProvider);
    expect(state.gate, AiGate.unavailable);
    expect(state.canSend, isFalse);
  });

  test('available status opens the chat with the cap', () async {
    final FakeAdapter adapter = FakeAdapter();
    adapter.on(
      'GET',
      '/ai/status',
      (RequestOptions options) =>
          FakeReply(statusCode: 200, json: statusJson(available: true)),
    );
    final ProviderContainer container = scriptedAi(adapter: adapter);

    await container.read(aiChatControllerProvider.notifier).loadStatus();

    final AiChatState state = container.read(aiChatControllerProvider);
    expect(state.gate, AiGate.ready);
    expect(state.maxChars, 50);
    expect(state.canSend, isTrue);
  });

  test('500 status moves the gate to failed', () async {
    final FakeAdapter adapter = FakeAdapter();
    adapter.on(
      'GET',
      '/ai/status',
      (RequestOptions options) =>
          FakeReply(statusCode: 500, json: envelope('internal_error')),
    );
    final ProviderContainer container = scriptedAi(adapter: adapter);

    await container.read(aiChatControllerProvider.notifier).loadStatus();

    final AiChatState state = container.read(aiChatControllerProvider);
    expect(state.gate, AiGate.failed);
  });
}

void sendTests() {
  group('AiChatController send', () {
    test('send/receive appends bubbles and keeps the id', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on(
        'GET',
        '/ai/status',
        (RequestOptions o) =>
            FakeReply(statusCode: 200, json: statusJson(available: true)),
      );
      adapter.on(
        'POST',
        '/ai/messages',
        (RequestOptions o) =>
            FakeReply(statusCode: 200, json: messageJson(conversationId: 9)),
      );
      final ProviderContainer c = scriptedAi(adapter: adapter);
      final AiChatController ctrl = c.read(aiChatControllerProvider.notifier);
      await ctrl.loadStatus();

      await ctrl.send('hello');

      final AiChatState s = c.read(aiChatControllerProvider);
      expect(s.sending, isFalse);
      expect(s.conversationId, 9);
      expect(s.messages, hasLength(2));
      expect(s.messages[0].role, AiBubbleRole.user);
      expect(s.messages[1].role, AiBubbleRole.assistant);
      expect(s.messages[1].text, 'assistant reply');
    });

    test('429 latches the quota state', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on(
        'GET',
        '/ai/status',
        (RequestOptions o) =>
            FakeReply(statusCode: 200, json: statusJson(available: true)),
      );
      adapter.on(
        'POST',
        '/ai/messages',
        (RequestOptions o) =>
            FakeReply(statusCode: 429, json: envelope('rate_limited')),
      );
      final ProviderContainer c = scriptedAi(adapter: adapter);
      final AiChatController ctrl = c.read(aiChatControllerProvider.notifier);
      await ctrl.loadStatus();

      await ctrl.send('hello');

      final AiChatState s = c.read(aiChatControllerProvider);
      expect(s.quotaExhausted, isTrue);
      expect(s.canSend, isFalse);
      expect(s.errorCode, AppErrorCode.rateLimited);
    });

    test('404 resets the conversation id', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on(
        'GET',
        '/ai/status',
        (RequestOptions o) =>
            FakeReply(statusCode: 200, json: statusJson(available: true)),
      );
      adapter.on(
        'POST',
        '/ai/messages',
        (RequestOptions o) =>
            FakeReply(statusCode: 404, json: envelope('not_found')),
      );
      final ProviderContainer c = scriptedAi(adapter: adapter);
      final AiChatController ctrl = c.read(aiChatControllerProvider.notifier);
      await ctrl.loadStatus();

      await ctrl.send('hello');

      final AiChatState s = c.read(aiChatControllerProvider);
      expect(s.conversationId, isNull);
      expect(s.errorCode, AppErrorCode.notFound);
    });

    test('over-limit text never hits the network', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on(
        'GET',
        '/ai/status',
        (RequestOptions o) =>
            FakeReply(statusCode: 200, json: statusJson(available: true)),
      );
      final ProviderContainer c = scriptedAi(adapter: adapter);
      final AiChatController ctrl = c.read(aiChatControllerProvider.notifier);
      await ctrl.loadStatus();

      await ctrl.send('x' * 51);

      final AiChatState s = c.read(aiChatControllerProvider);
      expect(s.tooLong, isTrue);
      expect(s.messages, isEmpty);
      expect(adapter.count('POST', '/ai/messages'), 0);
    });

    test('server error maps to its code', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on(
        'GET',
        '/ai/status',
        (RequestOptions o) =>
            FakeReply(statusCode: 200, json: statusJson(available: true)),
      );
      adapter.on(
        'POST',
        '/ai/messages',
        (RequestOptions o) =>
            FakeReply(statusCode: 500, json: envelope('internal_error')),
      );
      final ProviderContainer c = scriptedAi(adapter: adapter);
      final AiChatController ctrl = c.read(aiChatControllerProvider.notifier);
      await ctrl.loadStatus();

      await ctrl.send('hello');

      final AiChatState s = c.read(aiChatControllerProvider);
      expect(s.errorCode, AppErrorCode.internalError);
      expect(s.quotaExhausted, isFalse);
    });
  });
}
