/// M1: watch capability matrix — brand x platform -> status + data path.
///
/// Never mark an `unverified` or `dependsOnWatchApp` entry as `supported`
/// without a filled-in row in
/// docs/engineering/mobile/connected-devices-test-checklist.md.
library;

import 'package:test_p1/core/features/health/health_platform.dart';

/// The delivery status of one brand on one platform.
enum BrandMatrixStatus {
  /// Data flows today through the documented path.
  supported,

  /// Data flows only when the watch maker's companion app syncs it in.
  dependsOnWatchApp,

  /// The vendor does not allow this combination at all.
  notPossibleOnPlatform,

  /// Possibly possible; must be verified on a real device first.
  unverified,
}

/// One cell of the brand x platform matrix.
class WatchCapabilityEntry {
  const WatchCapabilityEntry({
    required this.brand,
    required this.platform,
    required this.status,
    required this.dataPath,
    required this.guidanceKey,
  });

  /// Watch brand this row describes.
  final WatchBrand brand;

  /// Mobile OS this row describes.
  final HealthPlatform platform;

  /// Delivery status of this combination.
  final BrandMatrixStatus status;

  /// Short machine path label (e.g. `samsung_health_to_health_connect`).
  final String dataPath;

  /// Localization key for the Farsi guidance line.
  final String guidanceKey;

  /// Maps onto the scaffolding [WatchCapability] the UI already renders.
  WatchCapability get capability => switch (status) {
    BrandMatrixStatus.supported => WatchCapability.supported,
    BrandMatrixStatus.dependsOnWatchApp => WatchCapability.dependsOnWatchApp,
    BrandMatrixStatus.notPossibleOnPlatform =>
      WatchCapability.notPossibleOnPlatform,
    BrandMatrixStatus.unverified => WatchCapability.unverified,
  };
}

/// The six specified combinations, in brand-major order.
const List<WatchCapabilityEntry> kWatchCapabilityMatrix =
    <WatchCapabilityEntry>[
      WatchCapabilityEntry(
        brand: WatchBrand.samsung,
        platform: HealthPlatform.android,
        status: BrandMatrixStatus.supported,
        dataPath: 'samsung_health_to_health_connect',
        guidanceKey: 'brandGuidanceSamsungAndroid',
      ),
      WatchCapabilityEntry(
        brand: WatchBrand.samsung,
        platform: HealthPlatform.ios,
        status: BrandMatrixStatus.notPossibleOnPlatform,
        dataPath: 'not_available_on_ios',
        guidanceKey: 'brandGuidanceSamsungIos',
      ),
      WatchCapabilityEntry(
        brand: WatchBrand.apple,
        platform: HealthPlatform.android,
        status: BrandMatrixStatus.notPossibleOnPlatform,
        dataPath: 'not_available_on_android',
        guidanceKey: 'brandGuidanceAppleAndroid',
      ),
      WatchCapabilityEntry(
        brand: WatchBrand.apple,
        platform: HealthPlatform.ios,
        status: BrandMatrixStatus.supported,
        dataPath: 'apple_watch_to_healthkit',
        guidanceKey: 'brandGuidanceAppleIos',
      ),
      WatchCapabilityEntry(
        brand: WatchBrand.xiaomi,
        platform: HealthPlatform.android,
        status: BrandMatrixStatus.dependsOnWatchApp,
        dataPath: 'mi_fitness_or_zepp_to_health_connect',
        guidanceKey: 'brandGuidanceXiaomiAndroid',
      ),
      WatchCapabilityEntry(
        brand: WatchBrand.xiaomi,
        platform: HealthPlatform.ios,
        status: BrandMatrixStatus.unverified,
        dataPath: 'xiaomi_app_to_apple_health_maybe',
        guidanceKey: 'brandGuidanceXiaomiIos',
      ),
    ];

/// Looks up one matrix cell. `unknown` brands have no row and read as
/// [BrandMatrixStatus.unverified] with an empty path.
WatchCapabilityEntry watchCapabilityEntry(
  WatchBrand brand,
  HealthPlatform platform,
) {
  for (final WatchCapabilityEntry entry in kWatchCapabilityMatrix) {
    if (entry.brand == brand && entry.platform == platform) return entry;
  }
  return WatchCapabilityEntry(
    brand: brand,
    platform: platform,
    status: BrandMatrixStatus.unverified,
    dataPath: '',
    guidanceKey: 'brandGuidanceUnverified',
  );
}
