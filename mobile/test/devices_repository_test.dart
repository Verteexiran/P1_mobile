import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/devices/device_status.dart';
import 'package:test_p1/core/features/devices/device_store.dart';
import 'package:test_p1/core/features/devices/devices_repository.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/sync_dtos.dart';
import 'package:test_p1/core/network/token_store.dart';

import 'auth_repository_test.dart' show envelope, scriptedClient;
import 'fake_adapter.dart';

/// F06 devices repository tests over the scripted F02 transport.
void main() {
  Map<String, Object?> deviceJson({int id = 3}) {
    return <String, Object?>{
      'id': id,
      'name': 'Pixel 9',
      'external_id': 'android-abc123',
      'source': <String, Object?>{
        'id': 1,
        'key': 'manual',
        'display_name': 'Manual entry',
      },
      'created_at': '2026-10-03T10:30:00Z',
      'updated_at': '2026-10-03T10:30:00Z',
      'brand_new_key': 'ignored',
    };
  }

  DevicesRepository repoFor(FakeAdapter adapter, {TokenStore? tokens}) {
    final ApiClient client = scriptedClient(adapter: adapter, tokens: tokens);
    addTearDown(client.close);
    return DevicesRepository(client: client, store: _MemoryDeviceStore());
  }

  group('DevicesRepository list', () {
    test('GET /devices with limit/offset parses items leniently', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/devices?limit=100&offset=0', (RequestOptions o) {
        return FakeReply(
          statusCode: 200,
          json: <String, Object?>{
            'items': <Object?>[deviceJson(id: 3), deviceJson(id: 4)],
            'page': <String, Object?>{
              'limit': 100,
              'offset': 0,
              'has_more': false,
            },
          },
        );
      });
      final InMemoryTokenStore tokens = InMemoryTokenStore();
      await tokens.save(accessToken: 'access-1', refreshToken: 'refresh-1');
      final DevicesRepository repo = repoFor(adapter, tokens: tokens);

      final List<DeviceRead> items = await repo.listDevices();

      expect(items.map((DeviceRead d) => d.id), <int>[3, 4]);
      expect(items.first.source, 'manual');
      expect(adapter.calls.single.bearer, 'access-1');
    });

    test('401 arrives as UnauthorizedFailure', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/devices?limit=100&offset=0', (RequestOptions o) {
        return FakeReply(statusCode: 401, json: envelope('unauthorized'));
      });

      try {
        await repoFor(adapter).listDevices();
        fail('expected AppFailure');
      } on AppFailure catch (failure) {
        expect(failure, isA<UnauthorizedFailure>());
      }
    });
  });

  group('DevicesRepository register', () {
    test('POST /devices sends exact body with no user_id', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('POST', '/devices', (RequestOptions o) {
        return FakeReply(statusCode: 201, json: deviceJson());
      });
      final DevicesRepository repo = repoFor(adapter);

      final String? id = await repo.registerDevice(
        name: 'Pixel 9',
        sourceKey: 'manual',
        externalId: 'android-abc123',
      );

      expect(id, '3');
      final RecordedCall call = adapter.calls.single;
      final Map<String, Object?> body = (call.body as DeviceRegistrationRequest)
          .toJson();
      expect(body['name'], 'Pixel 9');
      expect(body['source_key'], 'manual');
      expect(body['external_id'], 'android-abc123');
      expect(body, isNot(contains('user_id')));
    });

    test('409 conflict returns null instead of throwing', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('POST', '/devices', (RequestOptions o) {
        return FakeReply(statusCode: 409, json: envelope('conflict'));
      });

      expect(
        await repoFor(adapter).registerDevice(
          name: 'Pixel 9',
          sourceKey: 'manual',
          externalId: 'android-abc123',
        ),
        isNull,
      );
    });
  });

  group('DevicesRepository validation', () {
    test('422 arrives as ValidationFailure', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('POST', '/devices', (RequestOptions o) {
        return FakeReply(statusCode: 422, json: envelope('validation_error'));
      });
      try {
        await repoFor(adapter).registerDevice(
          name: 'Pixel 9',
          sourceKey: 'nope',
          externalId: 'android-abc123',
        );
        fail('expected AppFailure');
      } on AppFailure catch (failure) {
        expect(failure, isA<ValidationFailure>());
      }
    });
  });

  group('DevicesRepository status and sources', () {
    test('GET status parses synced', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/devices/3/status', (RequestOptions o) {
        return const FakeReply(
          statusCode: 200,
          json: <String, Object?>{
            'device_id': 3,
            'status': 'synced',
            'last_sync_at': '2026-10-03T10:30:00Z',
            'source_key': 'manual',
            'message': null,
          },
        );
      });
      final DeviceStatusInfo info = await repoFor(adapter)
          .getDeviceStatusFor(3);
      expect(info.parsed, DeviceStatus.synced);
    });

    test('404 status is NotFoundFailure', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/devices/99/status', (RequestOptions o) {
        return FakeReply(statusCode: 404, json: envelope('not_found'));
      });
      try {
        await repoFor(adapter).getDeviceStatusFor(99);
        fail('expected AppFailure');
      } on AppFailure catch (failure) {
        expect(failure, isA<NotFoundFailure>());
      }
    });

    test('unknown status collapses to unknown', () {
      expect(
        DeviceStatusParsing.fromName('brand_new_state'),
        DeviceStatus.unknown,
      );
    });

    test('GET sources parses list', () async {
      final FakeAdapter adapter = FakeAdapter();
      adapter.on('GET', '/devices/sources', (RequestOptions o) {
        return const FakeReply(
          statusCode: 200,
          json: <String, Object?>{
            'items': <Object?>[
              <String, Object?>{'key': 'manual', 'display_name': 'x'},
            ],
          },
        );
      });
      final List<HealthSourceRef> sources = await repoFor(adapter).getSources();
      expect(sources.single.key, 'manual');
    });
  });
}

class _MemoryDeviceStore implements DeviceStore {
  String? _id;

  @override
  Future<void> clear() async => _id = null;

  @override
  Future<String?> readDeviceId() async => _id;

  @override
  Future<void> writeDeviceId(String? deviceId) async => _id = deviceId;
}
