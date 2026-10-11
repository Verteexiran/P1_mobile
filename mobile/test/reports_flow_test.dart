import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/features/reports/report_cache.dart';
import 'package:test_p1/core/features/reports/reports_providers.dart';
import 'package:test_p1/core/features/reports/reports_repository.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/reports/report_detail_controller.dart';
import 'package:test_p1/features/reports/report_detail_state.dart';
import 'package:test_p1/features/reports/reports_controller.dart';
import 'package:test_p1/features/reports/reports_state.dart';

import 'auth_repository_test.dart' show envelope;
import 'fake_adapter.dart';

/// Builds controllers whose transport is scripted by [adapter].
ProviderContainer scriptedReports({
  required FakeAdapter adapter,
  ReportCache? cache,
}) {
  final Dio dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api/v1'));
  dio.httpClientAdapter = adapter;
  final ApiClient client = ApiClient(
    tokenStore: InMemoryTokenStore(),
    dio: dio,
    baseUrl: 'http://127.0.0.1:8000/api/v1',
  );
  addTearDown(client.close);
  final ProviderContainer c = ProviderContainer(
    overrides: <Override>[
      reportsRepositoryProvider.overrideWithValue(
        ReportsRepository(client: client),
      ),
      recordsOwnerStoreProvider.overrideWithValue(InMemoryRecordsOwnerStore()),
      if (cache != null)
        reportCacheProvider.overrideWith((Ref ref) async => cache),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Map<String, Object?> metaJson({int id = 11, String status = 'ready'}) {
  return <String, Object?>{
    'id': id,
    'key': 'weekly_summary',
    'title': 'Week 40',
    'status': status,
    'created_at': '2026-10-03T10:30:00Z',
    'updated_at': '2026-10-03T10:30:00Z',
  };
}

Map<String, Object?> listJson() {
  return <String, Object?>{
    'items': <Object?>[metaJson()],
    'page': <String, Object?>{
      'limit': 50,
      'offset': 0,
      'has_more': false,
      'total': 1,
    },
  };
}

Map<String, Object?> readJson({String status = 'ready', String? body}) {
  return <String, Object?>{
    ...metaJson(status: status),
    'body': body ?? '# Weekly Summary\n\nPeriod: ok.',
    'payload': <String, Object?>{
      'limitations': <Object?>['Not a diagnosis.'],
    },
  };
}

/// F09: request flow, not-ready, and offline fallback.
void main() {
  test('request posts then confirms and inserts at top', () async {
    final FakeAdapter a = FakeAdapter();
    a.on('POST', '/reports', (RequestOptions o) {
      return FakeReply(statusCode: 202, json: metaJson());
    });
    a.on('GET', '/reports/11', (RequestOptions o) {
      return FakeReply(statusCode: 200, json: readJson());
    });
    final ProviderContainer c = scriptedReports(adapter: a);

    final int? id = await c
        .read(reportsListControllerProvider.notifier)
        .request(key: 'weekly_summary');

    expect(id, 11);
    final ReportsListState s = c.read(reportsListControllerProvider);
    expect(s.items.single.id, 11);
    expect(a.count('POST', '/reports'), 1);
    expect(a.count('GET', '/reports/11'), 1);
  });

  test('pending body shows the not-ready state', () async {
    final FakeAdapter a = FakeAdapter();
    a.on('GET', '/reports/11', (RequestOptions o) {
      return FakeReply(
        statusCode: 200,
        json: readJson(status: 'pending', body: null),
      );
    });
    final ProviderContainer c = scriptedReports(adapter: a);

    await c.read(reportDetailControllerProvider.notifier).load(11);

    final ReportDetailState s = c.read(reportDetailControllerProvider);
    expect(s.notReady, isTrue);
    expect(s.report, isNotNull);
  });

  test('offline list keeps items with the offline flag', () async {
    final FakeAdapter a = FakeAdapter();
    a.on('GET', '/reports?limit=50&offset=0', (RequestOptions o) {
      return FakeReply(statusCode: 200, json: listJson());
    });
    final ProviderContainer c = scriptedReports(adapter: a);
    await c.read(reportsListControllerProvider.notifier).refresh();
    expect(c.read(reportsListControllerProvider).items, hasLength(1));

    a.on('GET', '/reports?limit=50&offset=0', (RequestOptions o) {
      throw DioException(
        requestOptions: o,
        type: DioExceptionType.connectionError,
      );
    });
    await c.read(reportsListControllerProvider.notifier).refresh();

    final ReportsListState s = c.read(reportsListControllerProvider);
    expect(s.offline, isTrue);
    expect(s.items, hasLength(1));
  });

  test('server error maps to its code', () async {
    final FakeAdapter a = FakeAdapter();
    a.on('GET', '/reports?limit=50&offset=0', (RequestOptions o) {
      return FakeReply(statusCode: 500, json: envelope('internal_error'));
    });
    final ProviderContainer c = scriptedReports(adapter: a);

    await c.read(reportsListControllerProvider.notifier).refresh();

    expect(c.read(reportsListControllerProvider).errorCode, 'internal_error');
  });
}
