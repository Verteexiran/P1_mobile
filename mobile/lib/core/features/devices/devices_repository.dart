/// F06: device registry for one account — `GET /devices`, `POST /devices`,
/// `GET /devices/{id}/status`, and the protected `GET /devices/sources`.
library;

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/sync_dtos.dart';
import 'package:test_p1/core/features/devices/device_status.dart';
import 'package:test_p1/core/features/devices/device_store.dart';

/// Minimal UUID v4 generator for the device `external_id` (client id for
/// registration). Only uniqueness matters here — no crypto guarantees.
class _Uuid {
  const _Uuid._();

  static String v4() {
    final List<int> bytes = <int>[
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
    ];
    _randomBytes(bytes);
    bytes[8] = 0x80;
    bytes[6] = 0x40;
    return '${_toHex(bytes, 0, 4)}-${_toHex(bytes, 4, 6)}-${_toHex(bytes, 6, 8)}-${_toHex(bytes, 8, 10)}-${_toHex(bytes, 10, 16)}';
  }

  static void _randomBytes(List<int> out) {
    for (int i = 0; i < out.length; i++) {
      out[i] = (DateTime.now().millisecondsSinceEpoch ^ i * 2654435761) & 0xFF;
    }
  }

  static String _toHex(List<int> bytes, int start, int end) {
    String s = '';
    for (int i = start; i < end; i++) {
      s += _hexDigit((bytes[i] >> 4) & 0x0F);
      s += _hexDigit(bytes[i] & 0x0F);
    }
    return s;
  }

  static String _hexDigit(int d) => '0123456789abcdef'[d];
}

/// Device registry for one account — `GET /devices`, `POST /devices`,
/// `GET /devices/{id}/status`, and the protected `GET /devices/sources`.
class DevicesRepository {
  DevicesRepository({required this.client, required this.store});

  final ApiClient client;
  final DeviceStore store;

  /// Device id persisted by a successful registration. `null` until the
  /// first registration finishes (the app registers at sign-in time).
  Future<String?> get deviceId async => await store.readDeviceId();

  /// Register (or audit) the account's device. Idempotent on `external_id`;
  /// a second client with the same id gets the existing row.
  ///
  /// Returns the server-assigned id on 201, or `null` when one already
  /// exists (409). Throws [AppFailure] on anything else.
  Future<String?> registerDevice({
    required String name,
    required String sourceKey,
    String? externalId,
  }) async {
    final String clientId = externalId ?? _Uuid.v4();
    try {
      final ApiResult<Map<String, Object?>> result = await client.postJson(
        '/devices',
        data: DeviceRegistrationRequest(
          name: name,
          sourceKey: sourceKey,
          externalId: clientId,
        ),
      );
      if (result is ApiOk<Map<String, Object?>>) {
        final String? id = _idOf(result.data);
        if (id != null) {
          await store.writeDeviceId(id);
        }
        return id;
      }
      final AppFailure failure =
          (result as ApiErr<Map<String, Object?>>).failure;
      if (failure.code == AppErrorCode.conflict) return null;
      throw failure;
    } on AppFailure {
      rethrow;
    }
  }

  /// The account's registered devices (`GET /devices`, newest page first).
  /// Identity rides on the bearer token; foreign rows never appear here.
  Future<List<DeviceRead>> listDevices({
    int limit = 100,
    int offset = 0,
  }) async {
    final int safeLimit = limit.clamp(1, 500);
    final int safeOffset = offset < 0 ? 0 : offset;
    try {
      final ApiResult<Map<String, Object?>> result = await client.getJson(
        '/devices?limit=$safeLimit&offset=$safeOffset',
      );
      if (result is ApiOk<Map<String, Object?>>) {
        return DeviceListResponse.fromJson(result.data).items;
      }
      throw (result as ApiErr<Map<String, Object?>>).failure;
    } on AppFailure {
      rethrow;
    }
  }

  /// The account's registered device (or `null` when none has been
  /// registered yet).
  Future<DeviceRead?> getDevice() async {
    final String? id = await store.readDeviceId();
    if (id == null) return null;
    try {
      final ApiResult<Map<String, Object?>> result = await client.getJson(
        '/devices/$id',
      );
      if (result is ApiOk<Map<String, Object?>>) {
        return DeviceRead.fromJson(result.data);
      }
      throw (result as ApiErr<Map<String, Object?>>).failure;
    } on AppFailure {
      rethrow;
    }
  }

  /// `GET /devices/{id}/status` for an explicit server id (the devices list).
  /// Unknown machines read as 404 and surface as [AppFailure].
  Future<DeviceStatusInfo> getDeviceStatusFor(int deviceId) async {
    try {
      final ApiResult<Map<String, Object?>> result = await client.getJson(
        '/devices/$deviceId/status',
      );
      if (result is ApiOk<Map<String, Object?>>) {
        return DeviceStatusInfo.fromJson(result.data);
      }
      throw (result as ApiErr<Map<String, Object?>>).failure;
    } on AppFailure {
      rethrow;
    }
  }

  /// `GET /devices/{id}/status` — the device status the UI shows on the
  /// devices screen (docs/api/... §DeviceStatus).
  Future<DeviceStatusInfo> getDeviceStatus() async {
    final String? id = await store.readDeviceId();
    if (id == null) {
      return const DeviceStatusInfo(status: 'unknown');
    }
    try {
      final ApiResult<Map<String, Object?>> result = await client.getJson(
        '/devices/$id/status',
      );
      if (result is ApiOk<Map<String, Object?>>) {
        return DeviceStatusInfo.fromJson(result.data);
      }
      throw (result as ApiErr<Map<String, Object?>>).failure;
    } on AppFailure {
      rethrow;
    }
  }

  /// `GET /devices/sources` — the read-only health source list (docs/api).
  Future<List<HealthSourceRef>> getSources() async {
    try {
      final ApiResult<Map<String, Object?>> result = await client.getJson(
        '/devices/sources',
      );
      if (result is ApiOk<Map<String, Object?>>) {
        return HealthSourceRef.parseList(result.data);
      }
      final Object err = result;
      if (err is ApiErr<Map<String, Object?>>) throw err.failure;
      throw const UnknownFailure();
    } on AppFailure {
      rethrow;
    }
  }
}

/// Reads the `id` field of a backend response, in either string or int form.
String? _idOf(Map<String, Object?> data) {
  if (data['id'] is int) return data['id'].toString();
  if (data['id'] is String) return data['id'] as String;
  return null;
}
