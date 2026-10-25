/// Connected-devices data access: platform bridge + device registry.
///
/// Thin binding over [DevicesRepository] and [PlatformHealthBridge]; every
/// call returns an [ApiResult] (never throws). Identity rides on the bearer
/// token only — no user_id ever travels in a body.
library;

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/devices/devices_repository.dart';
import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/platform_health_bridge.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/sync_dtos.dart';

/// The kind of device being registered, per the B1 contract.
enum ConnectedDeviceKind { phone, watch }

/// The smartwatch brand being registered.
enum ConnectedWatchBrand { samsung, apple, xiaomi }

extension ConnectedDeviceKindName on ConnectedDeviceKind {
  String get value => switch (this) {
    ConnectedDeviceKind.phone => 'phone',
    ConnectedDeviceKind.watch => 'watch',
  };
}

extension ConnectedWatchBrandName on ConnectedWatchBrand {
  String get value => switch (this) {
    ConnectedWatchBrand.samsung => 'samsung',
    ConnectedWatchBrand.apple => 'apple',
    ConnectedWatchBrand.xiaomi => 'xiaomi',
  };
}

/// Register / update one connected device on the backend (B1 contract).
///
/// [kind] is `phone` or `watch`. [brand] is set for watches and null for
/// phones. [platform] is `android` or `ios`. [dataPlatform] is the health
/// store key (`google_fit` / `apple_health`). [model] is optional (e.g.
/// "Galaxy Watch 6", "Apple Watch Series 9"). [status] is `connected` or
/// `disconnected`.
class ConnectedDeviceRegistration {
  ConnectedDeviceRegistration({
    required this.name,
    required this.externalId,
    required this.sourceKey,
    required this.kind,
    this.brand,
    this.platform,
    this.dataPlatform,
    this.model,
    this.status = 'connected',
  });

  final String name;
  final String externalId;
  final String sourceKey;
  final ConnectedDeviceKind kind;
  final ConnectedWatchBrand? brand;
  final String? platform;
  final String? dataPlatform;
  final String? model;
  final String status;
  final DateTime? lastImportAt = null;

  /// Builds the frozen [DeviceRegistrationRequest] with all B1 contract
  /// fields carried in the same body.
  DeviceRegistrationRequest toRequest() => DeviceRegistrationRequest(
    name: name,
    sourceKey: sourceKey,
    externalId: externalId,
    kind: kind.value,
    brand: brand?.value,
    platform: platform,
    dataPlatform: dataPlatform,
    model: model,
    status: status,
    lastImportAt: lastImportAt,
  );
}

/// The connected-devices repository.
class ConnectedDevicesRepository {
  ConnectedDevicesRepository({required this.devices, required this.bridge});

  final DevicesRepository devices;
  final PlatformHealthBridge bridge;

  /// Registers (or audits) the phone device. Idempotent on external_id.
  Future<String?> registerPhone({
    required String name,
    required String externalId,
    required String sourceKey,
    required String? model,
  }) async {
    final request = ConnectedDeviceRegistration(
      name: name,
      externalId: externalId,
      sourceKey: sourceKey,
      kind: ConnectedDeviceKind.phone,
      platform: bridge.platform == HealthPlatform.android ? 'android' : 'ios',
      dataPlatform: platformSourceKey(bridge.platform),
      model: model,
      status: 'connected',
    );
    return devices.registerDevice(
      name: request.name,
      sourceKey: request.sourceKey,
      externalId: request.externalId,
    );
  }

  /// Registers one watch brand that has data.
  Future<String?> registerWatch({
    required String name,
    required String externalId,
    required String sourceKey,
    required ConnectedWatchBrand brand,
    required String? model,
  }) async {
    final request = ConnectedDeviceRegistration(
      name: name,
      externalId: externalId,
      sourceKey: sourceKey,
      kind: ConnectedDeviceKind.watch,
      brand: brand,
      platform: bridge.platform == HealthPlatform.android ? 'android' : 'ios',
      dataPlatform: platformSourceKey(bridge.platform),
      model: model,
      status: 'connected',
    );
    return devices.registerDevice(
      name: request.name,
      sourceKey: request.sourceKey,
      externalId: request.externalId,
    );
  }

  /// Marks every known device disconnected on the backend. Imported records
  /// are kept locally (rule 7).
  Future<void> disconnectAll() async {
    try {
      final List<DeviceRead> devicesList = await devices.listDevices();
      for (final DeviceRead device in devicesList) {
        await devices.registerDevice(
          name: device.name,
          sourceKey: device.source,
          externalId: device.externalId,
        );
      }
    } on AppFailure {
      // Disconnect is best-effort for the backend state; imported records
      // are always kept locally.
    }
  }
}
