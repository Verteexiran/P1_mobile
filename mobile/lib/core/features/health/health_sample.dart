/// M1: raw sample the [HealthBridge] hands to the metric mapper.
///
/// One platform record (Health Connect record id / HealthKit UUID) becomes
/// one sample. No values are invented, estimated, or filled here.
library;

/// One raw reading from the OS health platform, in UTC.
class RawHealthSample {
  const RawHealthSample({
    required this.platformRecordId,
    required this.platformType,
    required this.value,
    this.secondaryValue,
    required this.unit,
    required this.startTimeUtc,
    required this.endTimeUtc,
    required this.originAppId,
    required this.originLabel,
    required this.deviceKind,
    this.deviceManufacturer,
    this.deviceModel,
  });

  /// Vendor record id, verbatim (Health Connect id / HealthKit UUID).
  final String platformRecordId;

  /// Platform data type key (e.g. `HEART_RATE`, `STEPS`, `SLEEP_SESSION`).
  final String platformType;

  /// Primary numeric value in [unit].
  final double value;

  /// Secondary value for composites (diastolic for blood pressure).
  final double? secondaryValue;

  /// Unit string exactly as the platform reported it.
  final String unit;

  /// Measurement window, always UTC.
  final DateTime startTimeUtc;

  /// Measurement window end, always UTC.
  final DateTime endTimeUtc;

  /// Origin app identifier (Android package / iOS bundle id), verbatim.
  final String originAppId;

  /// Human origin label (e.g. `Samsung Health`), verbatim.
  final String originLabel;

  /// Phone, watch, or unknown — never guessed (see device kind detection).
  final DeviceKindName deviceKind;

  /// Hardware manufacturer when the package exposes it, else null.
  final String? deviceManufacturer;

  /// Hardware model when the package exposes it, else null.
  final String? deviceModel;
}

/// Whether a sample came from the phone, a watch, or cannot be told.
///
/// `unknown` is honest: the `health` package exposes `deviceModel` on iOS
/// only (always null on Android), so most Android samples cannot be
/// attributed by hardware and stay `unknown` unless the brand rules match
/// the origin app id.
enum DeviceKindName { phone, watch, unknown }
