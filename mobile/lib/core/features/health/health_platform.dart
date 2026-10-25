/// Detects the running platform for the connected-devices screen.
///
/// The intro text names the platform-specific health store (Health Connect /
/// Samsung Health on Android, Apple Health on iOS), and the watch capability
/// matrix depends on the current OS. Nothing here touches the network.
library;

import 'dart:io' show Platform;

/// The mobile OS the app runs on.
enum HealthPlatform { android, ios }

/// The platform the app is currently running on.
///
/// Widget tests override the [healthPlatformProvider] seam so every brand x
/// OS combination can be exercised.
HealthPlatform currentHealthPlatform() {
  if (Platform.isIOS) return HealthPlatform.ios;
  return HealthPlatform.android;
}

/// The stable source key this platform's records are stored under.
///
/// Android writes `google_fit` (Health Connect / Samsung Health), iOS writes
/// `apple_health` (Apple Health). See docs/domain/health-data.md.
String platformSourceKey(HealthPlatform platform) {
  return switch (platform) {
    HealthPlatform.android => 'google_fit',
    HealthPlatform.ios => 'apple_health',
  };
}

/// The localization key naming this platform's health store, resolved by the
/// caller through [AppLocalizations].
String platformSourceLabelKey(HealthPlatform platform) {
  return switch (platform) {
    HealthPlatform.android => 'connectedPlatformAndroid',
    HealthPlatform.ios => 'connectedPlatformIos',
  };
}

/// A smartwatch brand the resolver can attribute a sample to.
///
/// M1 adds `unknown` to the scaffolding values for samples no rule matches.
/// Every switch over this enum keeps a default arm per rules.md.
enum WatchBrand { samsung, apple, xiaomi, unknown }

/// Already-localized brand names resolved through [AppLocalizations] keys.
const String kSamsungKey = 'brandSamsung';
const String kAppleKey = 'brandApple';
const String kXiaomiKey = 'brandXiaomi';

/// The capability of one watch brand on one platform, from the M1 matrix.
enum WatchCapability {
  supported,
  dependsOnWatchApp,
  notPossibleOnPlatform,
  unverified,
}

/// M1 capability matrix: brand x OS -> capability.
///
/// - supported            -> row enabled, \"پشتیبانی می‌شود\"
/// - dependsOnWatchApp    -> row enabled, \"بسته به اپ ساعت\"
/// - notPossibleOnPlatform-> row shown but disabled with a Farsi reason
/// - unverified           -> row enabled, \"تأیید نشده\"
WatchCapability watchCapability(WatchBrand brand, HealthPlatform platform) {
  return switch (brand) {
    WatchBrand.samsung =>
      platform == HealthPlatform.android
          ? WatchCapability.supported
          : WatchCapability.notPossibleOnPlatform,
    WatchBrand.apple =>
      platform == HealthPlatform.ios
          ? WatchCapability.supported
          : WatchCapability.notPossibleOnPlatform,
    // M1 matrix: xiaomi/android depends on the companion app sync switch,
    // xiaomi/ios is unverified until a real device proves the path.
    WatchBrand.xiaomi =>
      platform == HealthPlatform.android
          ? WatchCapability.dependsOnWatchApp
          : WatchCapability.unverified,
    WatchBrand.unknown => WatchCapability.unverified,
  };
}

/// Whether samples of this brand exist on the current device, when known.
///
/// `null` means not yet determined. When true and capability is supported,
/// the pill shows \"داده دریافت شد\" + last import time.
bool? brandHasSamples(WatchBrand brand) {
  return null;
}

/// The Farsi one-line reason a [WatchBrand] row is disabled on this platform.
String platformBrandDisabledReason(HealthPlatform platform, WatchBrand brand) {
  return switch (brand) {
    WatchBrand.samsung when platform == HealthPlatform.ios =>
      'مدل‌های ۴ و جدیدتر ساعت سامسونگ با آیفون سازگار نیستند.',
    WatchBrand.apple when platform == HealthPlatform.android =>
      'ساعت هوشمند اپل فقط با آیفون کار می‌کند.',
    _ => '',
  };
}
