/// State container for the connected-devices screen. Never throws; errors
/// become [connectError]/[importError]/[disconnectError] and the UI renders
/// the Farsi message.
///
/// Screen -> [ConnectedDevicesController] -> [ConnectedDevicesRepository] ->
/// [DevicesRepository] + [PlatformHealthBridge] (rules layering).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/connected_devices/connected_devices_providers.dart';
import 'package:test_p1/core/features/connected_devices/connected_devices_repository.dart';
import 'package:test_p1/core/features/connected_devices/connected_devices_state.dart';
import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/health_providers.dart';
import 'package:test_p1/core/features/health/platform_health_bridge.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';

/// Builds the initial watch brand rows for the current platform from the M1
/// capability matrix.
List<WatchBrandRow> _initialWatchRows(HealthPlatform platform) {
  return <WatchBrandRow>[
    for (final WatchBrand brand in WatchBrand.values)
      WatchBrandRow(
        brand: brand,
        capability: watchCapability(brand, platform),
        enabled:
            watchCapability(brand, platform) !=
            WatchCapability.notPossibleOnPlatform,
      ),
  ];
}

/// Controller for the connected-devices screen.
class ConnectedDevicesController extends Notifier<ConnectedDevicesState> {
  ConnectedDevicesController();

  bool _connecting = false;
  bool _importing = false;
  bool _disconnecting = false;

  @override
  ConnectedDevicesState build() {
    final HealthPlatform platform = ref.read(healthPlatformProvider);
    return ConnectedDevicesState(
      platform: platform,
      watchRows: _initialWatchRows(platform),
    );
  }

  /// Refreshes phone status, origin label, allowed data types, last import,
  /// and record count from the platform bridge.
  Future<void> refresh() async {
    final PlatformHealthBridge bridge = ref.read(platformHealthBridgeProvider);

    final HealthPermission permission = await bridge.permissionStatus();
    final PhoneStatus phoneStatus = _permissionToPhoneStatus(permission);

    final String? originLabel = await bridge.originLabel();
    final List<String> allowedTypes = await bridge
        .allowedDataTypes()
        .catchError((_) => <String>[]);
    final DateTime? lastImport = await bridge.lastImportTime();
    final int recordCount = await bridge.importedRecordCount();

    if (!ref.mounted) return;
    state = state.copyWith(
      phoneStatus: phoneStatus,
      phoneOriginLabel: () => originLabel,
      phoneAllowedDataTypes: allowedTypes,
      phoneLastImportAt: () => lastImport,
      phoneRecordCount: recordCount,
    );
  }

  PhoneStatus _permissionToPhoneStatus(HealthPermission p) {
    return switch (p) {
      HealthPermission.granted => PhoneStatus.connected,
      HealthPermission.denied => PhoneStatus.notConnected,
      HealthPermission.partial => PhoneStatus.needsPermission,
      HealthPermission.notInstalled => PhoneStatus.unavailable,
      HealthPermission.unsupported => PhoneStatus.unavailable,
    };
  }

  /// Connect flow: shows the explanation bottom sheet, then requests the OS
  /// permission, then registers the phone device and each watch brand that
  /// has data. There is exactly ONE connect action for the whole platform.
  Future<bool> connect() async {
    if (_connecting) return false;
    _connecting = true;
    state = state.copyWith(connecting: true, connectError: () => null);

    try {
      final PlatformHealthBridge bridge = ref.read(
        platformHealthBridgeProvider,
      );
      final ConnectedDevicesRepository repo = ref.read(
        connectedDevicesRepositoryProvider,
      );

      final bool installed = await bridge.isInstalled();
      if (!installed) {
        if (!ref.mounted) return false;
        state = state.copyWith(
          connecting: false,
          connectError: () => 'healthConnectNotInstalled',
        );
        return false;
      }

      final HealthPermission before = await bridge.permissionStatus();
      if (before == HealthPermission.granted) {
        await _ensureRegistered(repo);
        if (!ref.mounted) return false;
        state = state.copyWith(connecting: false);
        await refresh();
        return true;
      }

      final HealthPermission result = await bridge.requestPermission();
      if (result == HealthPermission.denied) {
        if (!ref.mounted) return false;
        state = state.copyWith(
          connecting: false,
          connectError: () => 'permissionDenied',
        );
        return false;
      }

      if (result != HealthPermission.granted &&
          result != HealthPermission.partial) {
        if (!ref.mounted) return false;
        state = state.copyWith(
          connecting: false,
          connectError: () => 'permissionUnknown',
        );
        return false;
      }

      await _ensureRegistered(repo);
      if (!ref.mounted) return false;
      state = state.copyWith(connecting: false);
      await refresh();
      return true;
    } on AppFailure catch (failure) {
      if (!ref.mounted) return false;
      state = state.copyWith(
        connecting: false,
        connectError: () => failure.resolvedCode,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      state = state.copyWith(connecting: false, connectError: () => 'unknown');
      return false;
    } finally {
      _connecting = false;
    }
  }

  Future<void> _ensureRegistered(ConnectedDevicesRepository repo) async {
    final PlatformHealthBridge bridge = ref.read(platformHealthBridgeProvider);
    final String model = await _deviceModel();
    final String sourceKey = platformSourceKey(bridge.platform);

    await repo.registerPhone(
      name: _deviceName(),
      externalId: _deviceExternalId(),
      sourceKey: sourceKey,
      model: model,
    );

    for (final WatchBrandRow row in state.watchRows) {
      if (row.brand == WatchBrand.unknown) continue;
      if (row.capability == WatchCapability.supported &&
          brandHasSamples(row.brand) == true) {
        final ConnectedWatchBrand? brandEnum = _brandEnum(row.brand);
        if (brandEnum == null) continue;
        await repo.registerWatch(
          name: _watchBrandName(row.brand),
          externalId: 'watch-${row.brand.index}-${_deviceExternalId()}',
          sourceKey: sourceKey,
          brand: brandEnum,
          model: _watchModel(row.brand),
        );
      }
    }
  }

  String _deviceName() => 'این گوشی';
  String _deviceExternalId() =>
      'phone-${DateTime.now().millisecondsSinceEpoch}';
  Future<String> _deviceModel() async => 'این گوشی';

  String _watchBrandName(WatchBrand b) {
    return switch (b) {
      WatchBrand.samsung => 'سامسونگ',
      WatchBrand.apple => 'اپل',
      WatchBrand.xiaomi => 'شیائومی',
      WatchBrand.unknown => 'نامشخص',
    };
  }

  ConnectedWatchBrand? _brandEnum(WatchBrand b) {
    return switch (b) {
      WatchBrand.samsung => ConnectedWatchBrand.samsung,
      WatchBrand.apple => ConnectedWatchBrand.apple,
      WatchBrand.xiaomi => ConnectedWatchBrand.xiaomi,
      WatchBrand.unknown => null,
    };
  }

  String? _watchModel(WatchBrand b) => null;

  /// Import now: runs the M1 import then the existing sync, shows progress
  /// and a Farsi result. Refreshes Home and Insights afterwards.
  Future<void> importNow() async {
    if (_importing) return;
    _importing = true;
    state = state.copyWith(
      importing: true,
      importError: () => null,
      importResult: () => null,
    );

    try {
      final PlatformHealthBridge bridge = ref.read(
        platformHealthBridgeProvider,
      );
      final HealthImportResult result = await bridge.importData();

      if (!ref.mounted) return;
      if (result.succeeded) {
        state = state.copyWith(importing: false, importResult: () => result);
        ref.invalidate(dashboardControllerProvider);
        await refresh();
      } else {
        state = state.copyWith(
          importing: false,
          importError: () => result.error ?? 'importFailed',
        );
      }
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(
        importing: false,
        importError: () => failure.resolvedCode,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(importing: false, importError: () => 'unknown');
    } finally {
      _importing = false;
    }
  }

  /// Disconnect: stops importing, sets devices to disconnected on the
  /// backend, keeps already imported records, and offers opening system
  /// settings to revoke the OS permission.
  Future<void> disconnect() async {
    if (_disconnecting) return;
    _disconnecting = true;
    state = state.copyWith(disconnecting: true, disconnectError: () => null);

    try {
      final ConnectedDevicesRepository repo = ref.read(
        connectedDevicesRepositoryProvider,
      );
      await repo.disconnectAll();

      if (!ref.mounted) return;
      state = state.copyWith(
        disconnecting: false,
        phoneStatus: PhoneStatus.notConnected,
        phoneOriginLabel: () => null,
        phoneLastImportAt: () => null,
        phoneRecordCount: 0,
      );
    } on AppFailure catch (failure) {
      if (!ref.mounted) return;
      state = state.copyWith(
        disconnecting: false,
        disconnectError: () => failure.resolvedCode,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        disconnecting: false,
        disconnectError: () => 'unknown',
      );
    } finally {
      _disconnecting = false;
    }
  }

  /// Opens the system settings page where the permission can be revoked.
  Future<void> openSystemSettings() async {
    final PlatformHealthBridge bridge = ref.read(platformHealthBridgeProvider);
    await bridge.openSystemSettings();
  }
}
