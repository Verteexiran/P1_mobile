/// Backwards-compatible classifier over [MetricRanges].
///
/// New code should use `MetricRanges` in
/// `lib/features/home/domain/metric_ranges.dart` directly.
library;

import 'domain/metric_ranges.dart';

export 'domain/metric_ranges.dart'
    show MetricStatus, MetricEvaluation, MetricRanges;

/// Legacy band names kept for existing callers and tests.
enum MetricBand { normal, caution, danger, unknown }

/// Pure classifier: metric key plus numeric values in, band out.
class MetricBands {
  const MetricBands._();

  /// Classifies one reading. [secondary] is the diastolic half of a blood
  /// pressure reading; ignored for every other metric. [unit] selects the
  /// per-unit reference table; unknown units yield unknown, never normal.
  static MetricBand classify(
    String metricKey,
    double? value,
    double? secondary, [
    String? unit,
  ]) {
    final MetricStatus s = MetricRanges.classify(
      metricKey,
      value,
      secondary,
      unit,
    );
    return switch (s) {
      MetricStatus.normal => MetricBand.normal,
      MetricStatus.attention => MetricBand.caution,
      MetricStatus.danger => MetricBand.danger,
      MetricStatus.none => MetricBand.unknown,
    };
  }

  /// Whether the value is outside the plausible envelope for its unit.
  static bool isImplausible(
    String metricKey,
    double? value,
    double? secondary, [
    String? unit,
  ]) {
    return MetricRanges.isImplausible(metricKey, value, secondary, unit);
  }
}

/// Maps the legacy band onto the new status.
extension MetricBandStatusX on MetricBand {
  MetricStatus get status => switch (this) {
    MetricBand.normal => MetricStatus.normal,
    MetricBand.caution => MetricStatus.attention,
    MetricBand.danger => MetricStatus.danger,
    MetricBand.unknown => MetricStatus.none,
  };
}

/// Maps the new status onto the legacy band.
extension MetricStatusBandX on MetricStatus {
  MetricBand get band => switch (this) {
    MetricStatus.normal => MetricBand.normal,
    MetricStatus.attention => MetricBand.caution,
    MetricStatus.danger => MetricBand.danger,
    MetricStatus.none => MetricBand.unknown,
  };
}
