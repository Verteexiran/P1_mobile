import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/health/health_providers.dart';
import 'package:test_p1/core/features/connected_devices/connected_devices_controller.dart';
import 'package:test_p1/core/features/connected_devices/connected_devices_repository.dart';
import 'package:test_p1/core/features/connected_devices/connected_devices_state.dart';
import 'package:test_p1/core/features/sync/sync_providers.dart';

/// The connected-devices repository. Tests override with a fake.
final connectedDevicesRepositoryProvider = Provider<ConnectedDevicesRepository>(
  (ref) {
    return ConnectedDevicesRepository(
      devices: ref.read(devicesRepositoryProvider),
      bridge: ref.read(platformHealthBridgeProvider),
    );
  },
);

/// The connected-devices controller.
final connectedDevicesControllerProvider =
    NotifierProvider<ConnectedDevicesController, ConnectedDevicesState>(
      ConnectedDevicesController.new,
    );
