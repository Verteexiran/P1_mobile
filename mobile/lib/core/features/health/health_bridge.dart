/// M1: HealthBridge interface — reads health data from the OS platform.
///
/// Android = Health Connect (Samsung Health, Mi Fitness write into it).
/// iOS = HealthKit (Apple Watch writes into it). READ ACCESS ONLY — the app
/// never writes to the health platform.
///
/// This interface is the M1 domain contract. The scaffolding
/// [PlatformHealthBridge] (platform_health_bridge.dart) stays untouched;
/// [ScaffoldBridgeAdapter] below adapts it where the product UI needs it.
library;

import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/health_sample.dart';

/// Availability of the OS health platform.
enum HealthAvailability {
  /// This brand/platform combination cannot work (matrix says so).
  unsupported,

  /// Health Connect app missing (Android below 14 without the app).
  notInstalled,

  /// Installed but the user has not granted read permission yet.
  needsPermission,

  /// Ready to read.
  ready,
}

/// Backend metric keys M1 imports (contract `metric_type`s).
class HealthMetrics {
  const HealthMetrics._();

  /// The contract metrics M1 imports in one list.
  static const List<String> all = <String>[
    'heart_rate',
    'resting_heart_rate',
    'steps',
    'sleep',
    'spo2',
    'weight',
    'temperature',
    'blood_pressure',
    'glucose',
  ];
}

/// Status of one brand-gated read: when the matrix says
/// `notPossibleOnPlatform`, the app returns this without calling any
/// platform API.
class BrandReadStatus {
  const BrandReadStatus({required this.brand, required this.available});

  /// Brand that was asked about.
  final WatchBrand brand;

  /// False when the matrix forbids this brand on this platform.
  final bool available;

  bool get blocked => !available;
}

/// The M1 bridge contract: availability, permissions, raw reads.
///
/// Implementations: [FakeHealthBridge] (tests/diagnostics) and
/// [HealthPackageBridge] (health_package_bridge.dart, real `health` pkg).
abstract class HealthBridge {
  /// Which OS this bridge runs on.
  HealthPlatform get platform;

  /// Availability of the OS health store.
  Future<HealthAvailability> availability();

  /// Requests read permission for [metrics]. Never writes.
  Future<bool> requestPermissions(List<String> metrics);

  /// Which backend metric keys are currently granted.
  Future<List<String>> grantedMetrics();

  /// Reads raw samples for [metrics] in [fromUtc, toUtc).
  ///
  /// Returns platform record id, metric value + unit, UTC window, origin
  /// app id/label, and device kind/manufacturer/model when exposed.
  Future<List<RawHealthSample>> readSince(
    List<String> metrics,
    DateTime fromUtc,
    DateTime toUtc,
  );

  /// Brand gate: returns `blocked` for `notPossibleOnPlatform` cells
  /// without touching any platform API.
  BrandReadStatus brandStatus(WatchBrand brand);
}
