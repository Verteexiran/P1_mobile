import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/features/ai/ai_providers.dart';
import 'package:test_p1/core/features/ai/ai_repository.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/ai/ai_screen.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'fake_adapter.dart';

/// Pumps the AI tab over a scripted transport in the Farsi/RTL shell.
Future<ProviderContainer> pumpAi(WidgetTester t, FakeAdapter a) async {
  final Dio dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api/v1'));
  dio.httpClientAdapter = a;
  final ApiClient client = ApiClient(
    tokenStore: InMemoryTokenStore(),
    dio: dio,
    baseUrl: 'http://127.0.0.1:8000/api/v1',
  );
  final ProviderContainer c = ProviderContainer(
    overrides: <Override>[
      aiRepositoryProvider.overrideWithValue(AiRepository(client: client)),
    ],
  );
  addTearDown(client.close);
  addTearDown(c.dispose);
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: const MaterialApp(
        locale: AppConfig.locale,
        supportedLocales: <Locale>[AppConfig.locale],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        debugShowCheckedModeBanner: false,
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: AiScreen(),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return c;
}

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
  };
}

Map<String, Object?> messageJson() {
  return <String, Object?>{
    'conversation_id': 9,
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
  testWidgets('unavailable shows the calm state', (WidgetTester t) async {
    final FakeAdapter a = FakeAdapter();
    a.on(
      'GET',
      '/ai/status',
      (RequestOptions o) =>
          FakeReply(statusCode: 200, json: statusJson(available: false)),
    );
    await pumpAi(t, a);
    AppLocalizations l() => t.element(find.byType(AiScreen)).l10n;
    expect(find.text(l().aiUnavailableTitle), findsOneWidget);
    expect(find.text(l().aiUnavailableBody), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('429 shows quota and disables input', (WidgetTester t) async {
    final FakeAdapter a = FakeAdapter();
    a.on(
      'GET',
      '/ai/status',
      (RequestOptions o) =>
          FakeReply(statusCode: 200, json: statusJson(available: true)),
    );
    a.on(
      'POST',
      '/ai/messages',
      (RequestOptions o) =>
          FakeReply(statusCode: 429, json: envelope('rate_limited')),
    );
    await pumpAi(t, a);
    AppLocalizations l() => t.element(find.byType(AiScreen)).l10n;
    await t.enterText(find.byType(TextField), 'hello');
    await t.tap(find.byTooltip(l().aiSend));
    await t.pumpAndSettle();
    expect(find.text(l().aiQuotaTitle), findsOneWidget);
    expect(find.text(l().aiQuotaBody), findsOneWidget);
    expect(t.widget<TextField>(find.byType(TextField)).enabled, isFalse);
  });

  testWidgets('send/receive shows tinted bubbles', (WidgetTester t) async {
    final FakeAdapter a = FakeAdapter();
    a.on(
      'GET',
      '/ai/status',
      (RequestOptions o) =>
          FakeReply(statusCode: 200, json: statusJson(available: true)),
    );
    a.on(
      'POST',
      '/ai/messages',
      (RequestOptions o) => FakeReply(statusCode: 200, json: messageJson()),
    );
    await pumpAi(t, a);
    AppLocalizations l() => t.element(find.byType(AiScreen)).l10n;
    await t.enterText(find.byType(TextField), 'hello');
    await t.tap(find.byTooltip(l().aiSend));
    await t.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);
    expect(find.text('assistant reply'), findsOneWidget);
    expect(find.text(l().aiDisclaimer), findsOneWidget);
    Finder tinted(String text, Color color) {
      return find.ancestor(
        of: find.text(text),
        matching: find.byWidgetPredicate(
          (Widget w) =>
              w is Container &&
              (w.decoration as BoxDecoration?)?.color == color,
        ),
      );
    }

    expect(
      tinted(
        'assistant reply',
        t.element(find.byType(AiScreen)).tokens.berrySoft,
      ),
      findsOneWidget,
    );
    expect(
      tinted('hello', t.element(find.byType(AiScreen)).tokens.primarySoft),
      findsOneWidget,
    );
  });

  testWidgets('errors never show backend English', (WidgetTester t) async {
    final FakeAdapter a = FakeAdapter();
    a.on(
      'GET',
      '/ai/status',
      (RequestOptions o) =>
          FakeReply(statusCode: 200, json: statusJson(available: true)),
    );
    a.on(
      'POST',
      '/ai/messages',
      (RequestOptions o) =>
          FakeReply(statusCode: 500, json: envelope('internal_error')),
    );
    await pumpAi(t, a);
    AppLocalizations l() => t.element(find.byType(AiScreen)).l10n;
    await t.enterText(find.byType(TextField), 'hello');
    await t.tap(find.byTooltip(l().aiSend));
    await t.pumpAndSettle();
    expect(find.text(l().errorServer), findsOneWidget);
    expect(find.textContaining('English message'), findsNothing);
  });
}
