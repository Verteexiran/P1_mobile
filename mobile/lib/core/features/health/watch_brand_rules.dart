/// M1: watch brand rules — sample origin/device fields -> [WatchBrand].
///
/// Rules are data (constant lists), easy to extend, and covered by tests.
/// Verified later against the /dev/health-bridge diagnostic screen; whatever
/// real devices show wins over these starting values.
library;

import 'package:test_p1/core/features/health/health_platform.dart';

/// One origin rule: when the sample's origin identifier or label contains
/// [needle] (case-insensitive), attribute it to [brand].
class WatchBrandOriginRule {
  const WatchBrandOriginRule(this.needle, this.brand);

  /// Lowercase substring to look for in origin id/label.
  final String needle;

  /// Brand to attribute when the needle matches.
  final WatchBrand brand;
}

/// One device rule: when the manufacturer/model contains [needle]
/// (case-insensitive), attribute it to [brand].
class WatchBrandDeviceRule {
  const WatchBrandDeviceRule(this.needle, this.brand);

  /// Lowercase substring to look for in manufacturer/model.
  final String needle;

  /// Brand to attribute when the needle matches.
  final WatchBrand brand;
}

/// Android origin rules (Health Connect app package / label).
///
/// Starting values from the M1 brief; fixed by real-device diagnostics.
const List<WatchBrandOriginRule> kAndroidOriginRules = <WatchBrandOriginRule>[
  WatchBrandOriginRule('com.sec.android.app.shealth', WatchBrand.samsung),
  WatchBrandOriginRule('samsung health', WatchBrand.samsung),
  WatchBrandOriginRule('com.xiaomi.wearable', WatchBrand.xiaomi),
  WatchBrandOriginRule('com.xiaomi.hm.health', WatchBrand.xiaomi),
  WatchBrandOriginRule('mi fitness', WatchBrand.xiaomi),
  WatchBrandOriginRule('zepp', WatchBrand.xiaomi),
];

/// Android device rules (manufacturer/model exposed by the package).
const List<WatchBrandDeviceRule> kAndroidDeviceRules = <WatchBrandDeviceRule>[
  WatchBrandDeviceRule('samsung', WatchBrand.samsung),
  WatchBrandDeviceRule('galaxy watch', WatchBrand.samsung),
  WatchBrandDeviceRule('xiaomi', WatchBrand.xiaomi),
  WatchBrandDeviceRule('amazfit', WatchBrand.xiaomi),
  WatchBrandDeviceRule('huami', WatchBrand.xiaomi),
];

/// iOS origin rules (HealthKit source bundle/label).
const List<WatchBrandOriginRule> kIosOriginRules = <WatchBrandOriginRule>[
  WatchBrandOriginRule('mi fitness', WatchBrand.xiaomi),
  WatchBrandOriginRule('zepp', WatchBrand.xiaomi),
  WatchBrandOriginRule('xiaomi', WatchBrand.xiaomi),
  WatchBrandOriginRule('samsung', WatchBrand.samsung),
];

/// iOS device rules (manufacturer + hardware name).
///
/// Apple Watch reports manufacturer "Apple" with a hardware name starting
/// with "Watch" — that is the only device-form claim M1 makes on iOS.
const List<WatchBrandDeviceRule> kIosDeviceRules = <WatchBrandDeviceRule>[
  WatchBrandDeviceRule('galaxy watch', WatchBrand.samsung),
  WatchBrandDeviceRule('xiaomi', WatchBrand.xiaomi),
  WatchBrandDeviceRule('amazfit', WatchBrand.xiaomi),
  WatchBrandDeviceRule('huami', WatchBrand.xiaomi),
];

/// Resolves one sample to a brand.
///
/// [platform] selects the rule lists. Origin matches win over device
/// matches (the writer app knows more than the hardware string). Apple
/// Watch on iOS is detected from manufacturer "apple" + hardware starting
/// with "watch" before the generic rules run. Anything else is
/// [WatchBrand.unknown] — never guessed.
WatchBrand resolveWatchBrand({
  required HealthPlatform platform,
  String? originId,
  String? originLabel,
  String? deviceManufacturer,
  String? deviceModel,
}) {
  final String originHaystack = '${originId ?? ''} ${originLabel ?? ''}'
      .toLowerCase();
  final String deviceHaystack =
      '${deviceManufacturer ?? ''} ${deviceModel ?? ''}'.toLowerCase();

  if (platform == HealthPlatform.ios &&
      deviceManufacturer != null &&
      deviceManufacturer.toLowerCase() == 'apple' &&
      deviceModel != null &&
      deviceModel.toLowerCase().startsWith('watch')) {
    return WatchBrand.apple;
  }

  final List<WatchBrandOriginRule> originRules =
      platform == HealthPlatform.android
      ? kAndroidOriginRules
      : kIosOriginRules;
  for (final WatchBrandOriginRule rule in originRules) {
    if (originHaystack.contains(rule.needle)) return rule.brand;
  }

  final List<WatchBrandDeviceRule> deviceRules =
      platform == HealthPlatform.android
      ? kAndroidDeviceRules
      : kIosDeviceRules;
  for (final WatchBrandDeviceRule rule in deviceRules) {
    if (deviceHaystack.contains(rule.needle)) return rule.brand;
  }

  return WatchBrand.unknown;
}
