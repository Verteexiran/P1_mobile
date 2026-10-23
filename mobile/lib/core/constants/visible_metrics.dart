/// The single source of truth for metric keys the app shows to users.
///
/// Resting heart rate is intentionally excluded: it stays in storage and in
/// the backend contract, but the app never displays or imports it.
const List<String> kVisibleMetrics = <String>[
  'heart_rate',
  'blood_pressure',
  'glucose',
  'weight',
  'spo2',
  'temperature',
  'steps',
  'sleep',
];
