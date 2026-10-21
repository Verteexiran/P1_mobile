/// F06: secure storage for the account's registered device id. The backend
/// generates it; the client never invents it. It is written once per
/// installation (idempotent on `external_id`) and read by the sync engine
/// and the devices UI.
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Key names for [SecureDeviceStore]. All values are UTF-8 strings.
class DeviceStoreKeys {
  DeviceStoreKeys._();

  static const String deviceId = 'device_id';
  static const String registeredAt = 'device_registered_at';
}

/// One-way read/write bridge to the platform keychain. The device id is a
/// server-issued value; nothing else device state lives in secure storage.
class SecureDeviceStore implements DeviceStore {
  const SecureDeviceStore({
    this.storage = const FlutterSecureStorage(),
    this.readTimeout = const Duration(seconds: 2),
    this.writeTimeout = const Duration(seconds: 5),
  });

  final FlutterSecureStorage storage;

  /// Keychain/plugin calls can stall (broken OEM keychains, missing plugin
  /// handlers in widget tests); sync must never hang on them. Generous
  /// enough for real devices, short enough for fake-async test clocks.
  final Duration readTimeout;
  final Duration writeTimeout;

  @override
  Future<String?> readDeviceId() async =>
      await storage.read(key: DeviceStoreKeys.deviceId).timeout(readTimeout);

  @override
  Future<void> writeDeviceId(String? deviceId) async {
    if (deviceId == null || deviceId.isEmpty) {
      await storage.delete(key: DeviceStoreKeys.deviceId).timeout(writeTimeout);
      return;
    }
    await storage
        .write(key: DeviceStoreKeys.deviceId, value: deviceId)
        .timeout(writeTimeout);
  }

  @override
  Future<void> clear() async => await storage.deleteAll().timeout(writeTimeout);
}

/// The interface the sync engine and tests consume, so the engine never
/// touches the platform plugin directly.
abstract class DeviceStore {
  Future<String?> readDeviceId();
  Future<void> writeDeviceId(String? deviceId);
  Future<void> clear();
}
