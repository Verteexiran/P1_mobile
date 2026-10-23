/// Contract metric catalog for manual entry.
///
/// Source of truth: `backend/app/schemas/health_record.py` (`MANUAL_METRICS`)
/// and `docs/domain/overview.md` manual table. Units are stored verbatim,
/// never converted.
class ManualMetric {
  const ManualMetric({
    required this.key,
    required this.defaultUnit,
    required this.needsSecondary,
  });
  final String key;
  final String defaultUnit;
  final bool needsSecondary;
}

class ManualMetrics {
  const ManualMetrics._();

  static const List<ManualMetric> all = <ManualMetric>[
    ManualMetric(key: 'heart_rate', defaultUnit: 'bpm', needsSecondary: false),
    ManualMetric(
      key: 'blood_pressure',
      defaultUnit: 'mmHg',
      needsSecondary: true,
    ),
    ManualMetric(key: 'glucose', defaultUnit: 'mg/dL', needsSecondary: false),
    ManualMetric(key: 'weight', defaultUnit: 'kg', needsSecondary: false),
    ManualMetric(key: 'spo2', defaultUnit: '%', needsSecondary: false),
    ManualMetric(key: 'temperature', defaultUnit: 'C', needsSecondary: false),
    ManualMetric(key: 'steps', defaultUnit: 'قدم', needsSecondary: false),
    ManualMetric(key: 'sleep', defaultUnit: 'min', needsSecondary: false),
  ];

  static ManualMetric byKey(String key) {
    for (final ManualMetric m in all) {
      if (m.key == key) return m;
    }
    return all.first;
  }

  static List<String> get keys => all.map((m) => m.key).toList(growable: false);
}
