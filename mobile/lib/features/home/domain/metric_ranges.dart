/// Single source of truth for Home gauge reference ranges.
///
/// Per metric and unit: normal range, attention range, display scale used to
/// position the arc, and the plausible physiological envelope. Values outside
/// the plausible envelope are danger plus a Farsi check-value hint. Metrics
/// with no defined range (weight) are status none, except an implausible
/// weight which is danger so the hint still appears. Unknown metrics or
/// units are none. Never defaults to normal.
///
/// Reference sources (descriptive context only, not a diagnosis):
/// - Heart rate: Mayo Clinic / AHA resting norm 60-100 bpm.
/// - Blood pressure: AHA/ACC categories (Normal below 120/80, Elevated
///   120-129 below 80, Stage 1 130-139 or 80-89, Stage 2 at/above 140/90,
///   crisis above 180 and/or above 120). Worse of sys/dia wins.
/// - Glucose: ADA fasting plasma glucose (normal below 100 mg/dL,
///   prediabetes 100-125, diabetes 126+, low below 70). The app does not
///   record fasting state; bands use the fasting scale as general reference.
///   1 mmol/L equals 18.01559 mg/dL.
/// - SpO2: general pulse-oximetry reference (normal 95-100, low 90-94,
///   seek care below 90).
/// - Temperature: general adult reference about 36.1-37.2 C normal, fever
///   at/above 38.0 C, hypothermia below 35.0 C.
/// - Weight: no universal normal, so neutral.
library;

/// Status of one reading against its reference range.
enum MetricStatus { normal, attention, danger, none }

/// Result of classifying one reading.
class MetricEvaluation {
  const MetricEvaluation({required this.status, required this.implausible});
  final MetricStatus status;

  /// True when outside the plausible envelope. UI shows the Farsi
  /// check-value hint; manual entry shows a calm warning, never blocks.
  final bool implausible;
}

/// Reference ranges, display scales and plausibility envelopes.
class MetricRanges {
  const MetricRanges._();

  /// Glucose conversion factor (mg/dL per mmol/L).
  static const double mgPerMmol = 18.01559;

  /// Classifies one reading. [secondary] is diastolic for blood pressure.
  static MetricEvaluation evaluate(
    String metricKey,
    double? value,
    double? secondary,
    String? unit,
  ) {
    switch (metricKey) {
      case 'heart_rate':
        return _single(
          value,
          normalMin: 60,
          normalMax: 100,
          attentionMin: 50,
          attentionMax: 110,
          plausibleMin: 20,
          plausibleMax: 250,
        );
      case 'blood_pressure':
        return _bloodPressure(value, secondary);
      case 'glucose':
        return _glucose(value, unit);
      case 'spo2':
        return _single(
          value,
          normalMin: 95,
          normalMax: 100,
          attentionMin: 90,
          attentionMax: 94.999,
          plausibleMin: 60,
          plausibleMax: 100,
        );
      case 'temperature':
        return _temperature(value, unit);
      case 'weight':
        return _weight(value, unit);
      default:
        return const MetricEvaluation(
          status: MetricStatus.none,
          implausible: false,
        );
    }
  }

  /// Status only, for callers that do not need the implausible flag.
  static MetricStatus classify(
    String metricKey,
    double? value,
    double? secondary,
    String? unit,
  ) {
    return evaluate(metricKey, value, secondary, unit).status;
  }

  /// Whether a typed value looks implausible for its metric and unit.
  static bool isImplausible(
    String metricKey,
    double? value,
    double? secondary,
    String? unit,
  ) {
    if (metricKey == 'blood_pressure') {
      if (value == null && secondary == null) return false;
      return evaluate(metricKey, value, secondary, unit).implausible;
    }
    if (value == null) return false;
    return evaluate(metricKey, value, secondary, unit).implausible;
  }

  /// Position of [value] on the display scale, 0..1, for the arc.
  /// Null means no scale, so UI draws a full neutral ring.
  static double? arcFraction(
    String metricKey,
    double? value,
    double? secondary,
    String? unit,
  ) {
    double? position;
    switch (metricKey) {
      case 'heart_rate':
        position = _fraction(value, min: 30, max: 180);
      case 'blood_pressure':
        position = _fraction(value, min: 70, max: 200);
      case 'glucose':
        position = _glucoseDisplay(value, unit);
      case 'spo2':
        position = _fraction(value, min: 80, max: 100);
      case 'temperature':
        position = _temperatureDisplay(value, unit);
      default:
        return null;
    }
    if (position == null) return null;
    return position.clamp(0.0, 1.0);
  }

  static double? displayMax(String metricKey) {
    switch (metricKey) {
      case 'spo2':
        return 100;
      default:
        return null;
    }
  }

  static double? displayMin(String metricKey) {
    switch (metricKey) {
      case 'spo2':
        return 0;
      default:
        return null;
    }
  }

  static double? chartMax(String metricKey) => displayMax(metricKey);
  static double? metricMax(String metricKey) => displayMax(metricKey);
  static double? yAxisMax(String metricKey) => displayMax(metricKey);
  static double? maxFor(String metricKey) => displayMax(metricKey);
  static double? displayUpper(String metricKey) => displayMax(metricKey);
  static double? displayLower(String metricKey) => displayMin(metricKey);
  static double? chartMin(String metricKey) => displayMin(metricKey);
  static double? metricMin(String metricKey) => displayMin(metricKey);
  static double? yAxisMin(String metricKey) => displayMin(metricKey);
  static double? minFor(String metricKey) => displayMin(metricKey);

  static MetricEvaluation _single(
    double? v, {
    required double normalMin,
    required double normalMax,
    required double attentionMin,
    required double attentionMax,
    required double plausibleMin,
    required double plausibleMax,
  }) {
    if (v == null || !v.isFinite) {
      return const MetricEvaluation(
        status: MetricStatus.none,
        implausible: false,
      );
    }
    if (v < plausibleMin || v > plausibleMax) {
      return const MetricEvaluation(
        status: MetricStatus.danger,
        implausible: true,
      );
    }
    if (v >= normalMin && v <= normalMax) {
      return const MetricEvaluation(
        status: MetricStatus.normal,
        implausible: false,
      );
    }
    if (v >= attentionMin && v <= attentionMax) {
      return const MetricEvaluation(
        status: MetricStatus.attention,
        implausible: false,
      );
    }
    return const MetricEvaluation(
      status: MetricStatus.danger,
      implausible: false,
    );
  }

  static MetricEvaluation _bloodPressure(double? sys, double? dia) {
    final bool sysMissing = sys == null || !sys.isFinite;
    final bool diaMissing = dia == null || !dia.isFinite;
    if (sysMissing && diaMissing) {
      return const MetricEvaluation(
        status: MetricStatus.none,
        implausible: false,
      );
    }
    final bool sysBad = !sysMissing && (sys < 50 || sys > 260);
    final bool diaBad = !diaMissing && (dia < 30 || dia > 180);
    if (sysBad || diaBad) {
      return const MetricEvaluation(
        status: MetricStatus.danger,
        implausible: true,
      );
    }
    final MetricStatus s = _bpHalf(sys, diastolic: false);
    final MetricStatus d = _bpHalf(dia, diastolic: true);
    return MetricEvaluation(status: _worse(s, d), implausible: false);
  }

  /// One half of a BP reading. Null half is ignored, never normal.
  static MetricStatus _bpHalf(double? v, {required bool diastolic}) {
    if (v == null || !v.isFinite) return MetricStatus.none;
    if (diastolic) {
      if (v < 80) return MetricStatus.normal;
      if (v <= 89) return MetricStatus.attention;
      return MetricStatus.danger;
    }
    if (v < 120) return MetricStatus.normal;
    if (v <= 139) return MetricStatus.attention;
    return MetricStatus.danger;
  }

  static MetricStatus _worse(MetricStatus a, MetricStatus b) {
    const List<MetricStatus> order = <MetricStatus>[
      MetricStatus.none,
      MetricStatus.normal,
      MetricStatus.attention,
      MetricStatus.danger,
    ];
    return order.indexOf(a) >= order.indexOf(b) ? a : b;
  }

  static MetricEvaluation _glucose(double? v, String? unit) {
    if (v == null || !v.isFinite) {
      return const MetricEvaluation(
        status: MetricStatus.none,
        implausible: false,
      );
    }
    final String u = _normUnit(unit);
    final bool isMmol = u == 'mmol/l' || u == 'mmol';
    final bool known = u.isEmpty || u == 'mg/dl' || u == 'mgdl' || isMmol;
    if (!known) {
      return const MetricEvaluation(
        status: MetricStatus.none,
        implausible: false,
      );
    }
    final double mgdl = isMmol ? v * mgPerMmol : v;
    if (mgdl < 20 || mgdl > 600) {
      return const MetricEvaluation(
        status: MetricStatus.danger,
        implausible: true,
      );
    }
    if (mgdl >= 70 && mgdl < 100) {
      return const MetricEvaluation(
        status: MetricStatus.normal,
        implausible: false,
      );
    }
    if (mgdl >= 100 && mgdl <= 125) {
      return const MetricEvaluation(
        status: MetricStatus.attention,
        implausible: false,
      );
    }
    return const MetricEvaluation(
      status: MetricStatus.danger,
      implausible: false,
    );
  }

  static MetricEvaluation _temperature(double? v, String? unit) {
    if (v == null || !v.isFinite) {
      return const MetricEvaluation(
        status: MetricStatus.none,
        implausible: false,
      );
    }
    final String u = _normUnit(unit);
    final bool isF =
        u == 'f' || u == 'fahrenheit' || u == 'farenheit' || u == 'degf';
    final bool isC =
        u.isEmpty ||
        u == 'c' ||
        u == 'celsius' ||
        u == 'degc' ||
        u == 'centigrade';
    if (!isF && !isC) {
      return const MetricEvaluation(
        status: MetricStatus.none,
        implausible: false,
      );
    }
    final double c = isF ? (v - 32) * 5 / 9 : v;
    if (c < 30 || c > 43) {
      return const MetricEvaluation(
        status: MetricStatus.danger,
        implausible: true,
      );
    }
    if (c >= 36.1 && c <= 37.2) {
      return const MetricEvaluation(
        status: MetricStatus.normal,
        implausible: false,
      );
    }
    if (c >= 35.0 && c < 38.0) {
      return const MetricEvaluation(
        status: MetricStatus.attention,
        implausible: false,
      );
    }
    return const MetricEvaluation(
      status: MetricStatus.danger,
      implausible: false,
    );
  }

  static MetricEvaluation _weight(double? v, String? unit) {
    if (v == null || !v.isFinite) {
      return const MetricEvaluation(
        status: MetricStatus.none,
        implausible: false,
      );
    }
    final String u = _normUnit(unit);
    double? kg;
    if (u.isEmpty || u == 'kg') {
      kg = v;
    } else if (u == 'lb' || u == 'lbs' || u == 'pound' || u == 'pounds') {
      kg = v * 0.45359237;
    } else {
      return const MetricEvaluation(
        status: MetricStatus.none,
        implausible: false,
      );
    }
    if (kg < 20 || kg > 300) {
      return const MetricEvaluation(
        status: MetricStatus.danger,
        implausible: true,
      );
    }
    return const MetricEvaluation(
      status: MetricStatus.none,
      implausible: false,
    );
  }

  static double? _fraction(
    double? v, {
    required double min,
    required double max,
  }) {
    if (v == null || !v.isFinite) return null;
    return (v - min) / (max - min);
  }

  static double? _glucoseDisplay(double? v, String? unit) {
    if (v == null || !v.isFinite) return null;
    final String u = _normUnit(unit);
    final bool isMmol = u == 'mmol/l' || u == 'mmol';
    final bool known = u.isEmpty || u == 'mg/dl' || u == 'mgdl' || isMmol;
    if (!known) return null;
    final double mgdl = isMmol ? v * mgPerMmol : v;
    return (mgdl - 50) / (300 - 50);
  }

  static double? _temperatureDisplay(double? v, String? unit) {
    if (v == null || !v.isFinite) return null;
    final String u = _normUnit(unit);
    final bool isF =
        u == 'f' || u == 'fahrenheit' || u == 'farenheit' || u == 'degf';
    final double c = isF ? (v - 32) * 5 / 9 : v;
    return (c - 34) / (40 - 34);
  }

  static String _normUnit(String? unit) {
    const String degree = '°';
    return (unit ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(degree, '')
        .replaceAll(' ', '');
  }
}
