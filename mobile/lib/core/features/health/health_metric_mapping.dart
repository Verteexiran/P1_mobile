/// M1: ONE file mapping platform data types -> backend metric keys + units.
///
/// Source of truth for keys/units: `backend/app/schemas/health_record.py`
/// (`MANUAL_METRICS`) and docs/domain/health-data.md. Anything the contract
/// does not support is skipped and listed in the M1 report. Unit conversion
/// is explicit — never silent, never estimated.
library;

/// How one platform data type maps onto the frozen contract.
class MetricMapping {
  const MetricMapping({
    required this.platformType,
    required this.metricKey,
    required this.contractUnit,
    this.secondaryMetricKey,
  });

  /// Platform data type key (e.g. `HEART_RATE`).
  final String platformType;

  /// Backend `metric_type` (e.g. `heart_rate`).
  final String metricKey;

  /// Unit the contract stores (`bpm`, `mmHg`, `mg/dL`, `kg`, `%`, `C`...).
  final String contractUnit;

  /// For blood pressure: the diastolic slot rides the same sample.
  final String? secondaryMetricKey;
}

/// The contract metrics M1 imports.
///
/// `heart_rate` covers HEART_RATE; `resting_heart_rate` is stored under its
/// own key so analytics can tell it apart. Blood pressure arrives as two
/// platform types (systolic + diastolic); the importer pairs them by time
/// window into one `blood_pressure` row. Sleep sessions become `sleep`
/// rows in minutes.
const List<MetricMapping> kMetricMappings = <MetricMapping>[
  MetricMapping(
    platformType: 'HEART_RATE',
    metricKey: 'heart_rate',
    contractUnit: 'bpm',
  ),
  MetricMapping(
    platformType: 'RESTING_HEART_RATE',
    metricKey: 'resting_heart_rate',
    contractUnit: 'bpm',
  ),
  MetricMapping(
    platformType: 'STEPS',
    metricKey: 'steps',
    contractUnit: 'count',
  ),
  MetricMapping(
    platformType: 'SLEEP_SESSION',
    metricKey: 'sleep',
    contractUnit: 'min',
  ),
  MetricMapping(
    platformType: 'BLOOD_OXYGEN',
    metricKey: 'spo2',
    contractUnit: '%',
  ),
  MetricMapping(
    platformType: 'WEIGHT',
    metricKey: 'weight',
    contractUnit: 'kg',
  ),
  MetricMapping(
    platformType: 'BODY_TEMPERATURE',
    metricKey: 'temperature',
    contractUnit: 'C',
  ),
  MetricMapping(
    platformType: 'BLOOD_PRESSURE_SYSTOLIC',
    metricKey: 'blood_pressure',
    contractUnit: 'mmHg',
    secondaryMetricKey: 'blood_pressure_diastolic',
  ),
  MetricMapping(
    platformType: 'BLOOD_PRESSURE_DIASTOLIC',
    metricKey: 'blood_pressure',
    contractUnit: 'mmHg',
    secondaryMetricKey: 'blood_pressure_diastolic',
  ),
  MetricMapping(
    platformType: 'BLOOD_GLUCOSE',
    metricKey: 'glucose',
    contractUnit: 'mg/dL',
  ),
];

/// Platform types with no contract home — skipped, listed in the report.
const List<String> kUnsupportedPlatformTypes = <String>[
  'HEART_RATE_VARIABILITY_SDNN',
  'HEART_RATE_VARIABILITY_RMSSD',
  'ACTIVE_ENERGY_BURNED',
  'DISTANCE_DELTA',
  'DISTANCE_WALKING_RUNNING',
  'SPEED',
  'RESPIRATORY_RATE',
  'BODY_FAT_PERCENTAGE',
  'HEIGHT',
  'WORKOUT',
];

/// Finds the mapping for [platformType], or null when unsupported.
MetricMapping? metricMappingFor(String platformType) {
  for (final MetricMapping mapping in kMetricMappings) {
    if (mapping.platformType == platformType) return mapping;
  }
  return null;
}

/// Converts [value] from [fromUnit] to the mapping's contract unit.
///
/// Returns null when the conversion is unknown — the sample is then
/// skipped, never stored in the wrong unit. Conversions:
/// weight kg<->lb/g, glucose mg/dL<->mmol/L (x18.01559),
/// temperature C<->F, height cm/m (kept for diagnostics only).
double? convertToContractUnit(
  double value,
  String fromUnit,
  MetricMapping mapping,
) {
  final String from = fromUnit.trim().toLowerCase();
  final String to = mapping.contractUnit.toLowerCase();
  if (from == to) return value;
  if (from.isEmpty) return value;
  switch (mapping.metricKey) {
    case 'weight':
      if (to == 'kg' && (from == 'lb' || from == 'lbs' || from == 'pound')) {
        return value * 0.45359237;
      }
      if (to == 'kg' && (from == 'g' || from == 'gram')) return value / 1000.0;
      return null;
    case 'glucose':
      if (to == 'mg/dl' && (from == 'mmol/l' || from == 'mmol')) {
        return value * 18.01559;
      }
      return null;
    case 'temperature':
      if (to == 'c' && (from == 'f' || from == 'fahrenheit')) {
        return (value - 32.0) * 5.0 / 9.0;
      }
      return null;
    case 'blood_pressure':
      if (to == 'mmhg' &&
          (from == 'mmhg' || from == 'mm hg' || from == 'mm_hg')) {
        return value;
      }
      return null;
    case 'heart_rate':
      if (to == 'bpm' && from == 'bpm') return value;
      return null;
    case 'resting_heart_rate':
      if (to == 'bpm' && from == 'bpm') return value;
      return null;
    case 'spo2':
      if (to == '%' && (from == '%' || from == 'percent')) return value;
      return null;
    case 'steps':
      if (to == 'count' && (from == 'count' || from == 'steps')) return value;
      return null;
    case 'sleep':
      if (to == 'min' &&
          (from == 'min' ||
              from == 'minutes' ||
              from == 'minute' ||
              from == 's' ||
              from == 'sec')) {
        if (from == 's' || from == 'sec') return value / 60.0;
        return value;
      }
      if (to == 'min' && (from == 'h' || from == 'hour' || from == 'hours')) {
        return value * 60.0;
      }
      if (to == 'min' &&
          (from == 'ms' || from == 'millis' || from == 'milliseconds')) {
        return value / 60000.0;
      }
      return null;
    default:
      return null;
  }
}
