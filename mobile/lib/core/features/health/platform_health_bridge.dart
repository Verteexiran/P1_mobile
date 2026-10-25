/// The platform bridge for reading health data from the OS health store.
///
/// On Android this wraps Health Connect (Samsung Health on Samsung devices);
/// on iOS it wraps Apple Health. The OS grants ONE permission for the whole
/// platform, so there is a single connect action — never one per card or
/// brand. Nothing here writes to the health store; the app only reads.
library;

import 'package:test_p1/core/features/health/health_platform.dart';

/// The result of asking the OS for health permission.
enum HealthPermission { granted, denied, partial, notInstalled, unsupported }

/// The result of importing data from the platform health store.
class HealthImportResult {
  const HealthImportResult({
    required this.newRecordCount,
    required this.lastImportAt,
    this.error,
  });

  /// Number of newly imported records.
  final int newRecordCount;

  /// When the import finished (UTC), or null when it never succeeded.
  final DateTime? lastImportAt;

  /// A friendly Farsi-facing error code when the import failed, or null.
  final String? error;

  bool get succeeded => error == null;
}

/// The abstract bridge the connected-devices controller uses to talk to the
/// OS health store. Widget tests override [platformHealthBridgeProvider] with
/// a fake.
abstract class PlatformHealthBridge {
  /// The platform this bridge runs on.
  HealthPlatform get platform;

  /// Whether the OS health store is installed/available on this device.
  Future<bool> isInstalled();

  /// The current OS-level health permission for this platform.
  Future<HealthPermission> permissionStatus();

  /// Shows the system permission dialog and returns the resulting status.
  /// Before calling, the app must show its own explanation bottom sheet.
  Future<HealthPermission> requestPermission();

  /// Imports health data from the platform store. Returns how many new
  /// records were added and when. May return [error] for denied/partial.
  Future<HealthImportResult> importData();

  /// Opens the system settings page where the user can revoke the permission.
  Future<void> openSystemSettings();

  /// Whether data can be attributed to a phone or a watch, or is unknown.
  /// When unknown, records are shown under the platform source with no fake
  /// classification.
  Future<DeviceKind> detectDeviceKind();

  /// The allowed data types this platform grants, as short labels.
  Future<List<String>> allowedDataTypes();

  /// The last import time reported by the platform, or null.
  Future<DateTime?> lastImportTime();

  /// The number of records imported from this platform so far.
  Future<int> importedRecordCount();

  /// The origin label for this platform when known (e.g. \"Samsung Health\").
  Future<String?> originLabel();
}

/// Whether imported data comes from the phone, a watch, or cannot be
/// attributed.
enum DeviceKind { phone, watch, unknown }
