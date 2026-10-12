/// Clinical reference bands for the Home health gauges.
///
/// Maps each metric's latest value to a [MetricBand] using published
/// reference cutoffs (see per-metric comments for sources). Bands are
/// informational context only — the app is not a doctor and these ranges
/// do not diagnose anything.
///
/// Conventions: green (normal) means inside the reference range, amber
/// (caution) means outside normal but not critical, red (danger) means a
/// critical range. Weight has no universal normal, so it never bands.
library;

/// Where a value sits against its clinical reference range.
enum MetricBand {
  /// Inside the reference range.
  normal,

  /// Outside normal but not critical.
  caution,

  /// Critical range.
  danger,

  /// No reference range applies (e.g. weight).
  unknown,
}

/// Pure classifier: metric key plus numeric values in, band out.
class MetricBands {
  const MetricBands._();

  /// Classifies one reading. [secondary] is the diastolic half of a blood
  /// pressure reading; ignored for every other metric.
  static MetricBand classify(
    String metricKey,
    double? value,
    double? secondary,
  ) {
    return switch (metricKey) {
      'heart_rate' => _heartRate(value),
      'blood_pressure' => _bloodPressure(value, secondary),
      'glucose' => _glucose(value),
      'spo2' => _spo2(value),
      'temperature' => _temperature(value),
      _ => MetricBand.unknown,
    };
  }

  /// Resting adult heart rate. Reference: Mayo Clinic / AHA resting norm
  /// 60-100 bpm; bradycardia below 60, tachycardia above 100. A 10 bpm
  /// buffer each side is caution, beyond that danger.
  static MetricBand _heartRate(double? v) {
    if (v == null) return MetricBand.unknown;
    if (v >= 60 && v <= 100) return MetricBand.normal;
    if (v >= 50 && v <= 110) return MetricBand.caution;
    return MetricBand.danger;
  }

  /// Blood pressure, worse of systolic/diastolic wins. Reference: AHA/ACC
  /// categories — Normal below 120/80, Elevated 120-129 below 80,
  /// Stage 1 130-139 or 80-89, Stage 2 at/above 140/90,
  /// crisis above 180 and/or above 120.
  static MetricBand _bloodPressure(double? sys, double? dia) {
    if (sys == null && dia == null) return MetricBand.unknown;
    final MetricBand s = _bpHalf(sys, diastolic: false);
    final MetricBand d = _bpHalf(dia, diastolic: true);
    return _worse(s, d);
  }

  /// One half of a BP reading against that half's scale.
  static MetricBand _bpHalf(double? v, {required bool diastolic}) {
    if (v == null) return MetricBand.normal;
    if (diastolic) {
      if (v < 80) return MetricBand.normal;
      if (v <= 89) return MetricBand.caution;
      if (v <= 120) return MetricBand.danger;
      return MetricBand.danger;
    }
    if (v < 120) return MetricBand.normal;
    if (v <= 139) return MetricBand.caution;
    return MetricBand.danger;
  }

  /// Fasting plasma glucose in mg/dL. Reference: ADA — normal below 100,
  /// prediabetes 100-125, diabetes 126 or higher. Judged against the
  /// fasting scale; the app does not record fasting state.
  static MetricBand _glucose(double? v) {
    if (v == null) return MetricBand.unknown;
    if (v < 100) return MetricBand.normal;
    if (v <= 125) return MetricBand.caution;
    return MetricBand.danger;
  }

  /// Blood oxygen saturation in percent. Reference: normal 95-100;
  /// below 95 caution, below 90 danger (hypoxemia concern).
  static MetricBand _spo2(double? v) {
    if (v == null) return MetricBand.unknown;
    if (v >= 95) return MetricBand.normal;
    if (v >= 90) return MetricBand.caution;
    return MetricBand.danger;
  }

  /// Body temperature in Celsius. Reference: normal about 36.1-37.2;
  /// fever at/above 38.0, hypothermia below 35.0.
  static MetricBand _temperature(double? v) {
    if (v == null) return MetricBand.unknown;
    if (v >= 36.1 && v <= 37.2) return MetricBand.normal;
    if (v >= 35.0 && v < 38.0) return MetricBand.caution;
    return MetricBand.danger;
  }

  /// Danger beats caution beats normal; unknown never wins over a real band.
  static MetricBand _worse(MetricBand a, MetricBand b) {
    const List<MetricBand> order = <MetricBand>[
      MetricBand.normal,
      MetricBand.unknown,
      MetricBand.caution,
      MetricBand.danger,
    ];
    return order.indexOf(a) >= order.indexOf(b) ? a : b;
  }
}
