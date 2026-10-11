import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/reports/report_dtos.dart';
import 'package:test_p1/core/features/reports/report_status.dart';
import 'package:test_p1/core/features/reports/reports_repository.dart';
import 'package:test_p1/core/network/api_client.dart';

import 'auth_repository_test.dart' show envelope, scriptedClient;
import 'fake_adapter.dart';

/// F09 repository tests over the scripted F02 transport.
void main() {
  Map<String, Object?> metaJson({
    int id = 11,
    String key = 'weekly_summary',
    String status = 'ready',
  }) {
    return <String, Object?>{
      'id': id,
      'key': key,
      'title': 'Week 40 summary',
      'status': status,
      'created_at': '2026-10-03T10:30:00Z',
      'updated_at': '2026-10-03T10:30:00Z',
      'brand_new_key': 'ignored',
    };
  }

  Map<String, Object?> readJson() {
    return <String, Object?>{
      ...metaJson(),
      'body': '# Weekly Summary\n\nPeriod: 2026-09-26 to 2026-10-02.',
      'payload': <String, Object?>{
        'key': 'weekly_summary',
        'limitations': <Object?>[
          'Data coverage is partial.',
          'This report is informational and is not a medical diagnosis.',
        ],
      },
    };
  }

  group('ReportsRepository request', () {
    test('posts exact key/title/params with no user_id', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('POST', '/reports', (RequestOptions o) {
        return FakeReply(statusCode: 202, json: metaJson());
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<ReportMetadataDto> r =
          await ReportsRepository(client: client).requestReport(
            key: 'custom_range',
            title: 'My range',
            start: '2026-09-26',
            end: '2026-10-02',
          );

      expect((r as ApiOk<ReportMetadataDto>).data.key, 'weekly_summary');
      final RecordedCall call = adapter.calls.single;
      final Map body = call.body as Map;
      expect(body['key'], 'custom_range');
      expect(body['title'], 'My range');
      expect((body['params'] as Map)['start'], '2026-09-26');
      expect((body['params'] as Map)['end'], '2026-10-02');
      expect(body, isNot(contains('user_id')));
    });

    test('non-custom omits params', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('POST', '/reports', (RequestOptions o) {
        return FakeReply(statusCode: 202, json: metaJson());
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      await ReportsRepository(client: client)
          .requestReport(key: 'weekly_summary');

      expect((adapter.calls.single.body as Map), isNot(contains('params')));
    });

    test('422 arrives as ValidationFailure', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('POST', '/reports', (RequestOptions o) {
        return FakeReply(statusCode: 422, json: envelope('validation_error'));
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<ReportMetadataDto> r = await ReportsRepository(
        client: client,
      ).requestReport(key: 'nope');

      expect(
        (r as ApiErr<ReportMetadataDto>).failure,
        isA<ValidationFailure>(),
      );
    });
  });

  group('ReportsRepository list', () {
    test('parses metadata page, ignores unknown keys', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/reports?limit=50&offset=0', (RequestOptions o) {
        return FakeReply(
          statusCode: 200,
          json: <String, Object?>{
            'items': <Object?>[metaJson(), metaJson(id: 12)],
            'page': <String, Object?>{
              'limit': 50,
              'offset': 0,
              'has_more': false,
              'total': 2,
            },
          },
        );
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<ReportListDto> r = await ReportsRepository(client: client)
          .list();

      final ReportListDto dto = (r as ApiOk<ReportListDto>).data;
      expect(dto.items, hasLength(2));
      expect(dto.total, 2);
      expect(dto.hasMore, isFalse);
      expect(dto.items.first.status, ReportStatus.ready);
    });
  });

  group('ReportsRepository getOne', () {
    test('parses body + limitations', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/reports/11', (RequestOptions o) {
        return FakeReply(statusCode: 200, json: readJson());
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<ReportReadDto> r = await ReportsRepository(client: client)
          .getOne(11);

      final ReportReadDto dto = (r as ApiOk<ReportReadDto>).data;
      expect(dto.body, contains('# Weekly Summary'));
      expect(dto.limitations, hasLength(2));
    });

    test('404 arrives as NotFoundFailure', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/reports/999', (RequestOptions o) {
        return FakeReply(statusCode: 404, json: envelope('not_found'));
      });
      final ApiClient client = scriptedClient(adapter: adapter);
      addTearDown(client.close);

      final ApiResult<ReportReadDto> r = await ReportsRepository(client: client)
          .getOne(999);

      expect((r as ApiErr<ReportReadDto>).failure, isA<NotFoundFailure>());
    });
  });
}
