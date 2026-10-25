/// Immutable UI state of the connected-devices screen.
///
/// Screen -> [ConnectedDevicesController] -> [ConnectedDevicesRepository] ->
/// [DevicesRepository] + [PlatformHealthBridge] (rules layering). Widgets
/// never call the bridge or the API directly.
library;

import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/platform_health_bridge.dart';

/// The phone's connection status to the OS health store, shown as a pill
/// with an icon + a word (color is never the only signal).
enum PhoneStatus { connected, notConnected, needsPermission, unavailable }

/// One brand row in the smartwatch card.
class WatchBrandRow {
  const WatchBrandRow({
    required this.brand,
    required this.capability,
    this.originLabel,
    this.lastImportAt,
    this.enabled = true,
  });

  final WatchBrand brand;
  final WatchCapability capability;
  final String? originLabel; // e.g. \"Samsung Health\", when known
  final DateTime? lastImportAt; // \"داده دریافت شد\" time when samples exist
  final bool enabled; // false for notPossibleOnPlatform rows
}

/// Immutable UI state.
class ConnectedDevicesState {
  const ConnectedDevicesState({
    this.platform = HealthPlatform.android,
    this.phoneStatus = PhoneStatus.notConnected,
    this.phoneOriginLabel,
    this.phoneAllowedDataTypes = const <String>[],
    this.phoneLastImportAt,
    this.phoneRecordCount = 0,
    this.watchRows = const <WatchBrandRow>[],
    this.connecting = false,
    this.importing = false,
    this.disconnecting = false,
    this.connectError,
    this.importError,
    this.importResult,
    this.disconnectError,
  });

  final HealthPlatform platform;
  final PhoneStatus phoneStatus;
  final String? phoneOriginLabel;
  final List<String> phoneAllowedDataTypes;
  final DateTime? phoneLastImportAt;
  final int phoneRecordCount;
  final List<WatchBrandRow> watchRows;
  final bool connecting;
  final bool importing;
  final bool disconnecting;
  final String? connectError;
  final String? importError;
  final HealthImportResult? importResult;
  final String? disconnectError;

  ConnectedDevicesState copyWith({
    HealthPlatform? platform,
    PhoneStatus? phoneStatus,
    String? Function()? phoneOriginLabel,
    List<String>? phoneAllowedDataTypes,
    DateTime? Function()? phoneLastImportAt,
    int? phoneRecordCount,
    List<WatchBrandRow>? watchRows,
    bool? connecting,
    bool? importing,
    bool? disconnecting,
    String? Function()? connectError,
    String? Function()? importError,
    HealthImportResult? Function()? importResult,
    String? Function()? disconnectError,
  }) {
    return ConnectedDevicesState(
      platform: platform ?? this.platform,
      phoneStatus: phoneStatus ?? this.phoneStatus,
      phoneOriginLabel: phoneOriginLabel != null
          ? phoneOriginLabel()
          : this.phoneOriginLabel,
      phoneAllowedDataTypes:
          phoneAllowedDataTypes ?? this.phoneAllowedDataTypes,
      phoneLastImportAt: phoneLastImportAt != null
          ? phoneLastImportAt()
          : this.phoneLastImportAt,
      phoneRecordCount: phoneRecordCount ?? this.phoneRecordCount,
      watchRows: watchRows ?? this.watchRows,
      connecting: connecting ?? this.connecting,
      importing: importing ?? this.importing,
      disconnecting: disconnecting ?? this.disconnecting,
      connectError: connectError != null ? connectError() : this.connectError,
      importError: importError != null ? importError() : this.importError,
      importResult: importResult != null ? importResult() : this.importResult,
      disconnectError: disconnectError != null
          ? disconnectError()
          : this.disconnectError,
    );
  }
}
