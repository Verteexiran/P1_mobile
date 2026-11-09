/// Health metric types used throughout the app.
enum HealthMetricType {
  heartRate,
  bloodPressure,
  glucose,
  weight,
  spo2,
  temperature,
}

/// A canonical health measurement metric.
class HealthMetric {
  final HealthMetricType type;
  final String title;
  final String value;
  final String? unit;
  final String? status;
  final DateTime? measuredAt;

  HealthMetric({
    required this.type,
    required this.title,
    required this.value,
    this.unit,
    this.status,
    this.measuredAt,
  });

  /// Get the short display key (e.g. "HR", "BP", "GL")
  String get displayKey {
    switch (type) {
      case HealthMetricType.heartRate:
        return 'HR';
      case HealthMetricType.bloodPressure:
        return 'BP';
      case HealthMetricType.glucose:
        return 'GL';
      case HealthMetricType.weight:
        return 'WT';
      case HealthMetricType.spo2:
        return 'O2';
      case HealthMetricType.temperature:
        return 'TE';
    }
  }

  /// Get the icon for this metric type
  IconData get icon {
    switch (type) {
      case HealthMetricType.heartRate:
        return Icons.favorite;
      case HealthMetricType.bloodPressure:
        return Icons.psychology;
      case HealthMetricType.glucose:
        return Icons.trending_up;
      case HealthMetricType.weight:
        return Icons.scale;
      case HealthMetricType.spo2:
        return Icons.fiber_manual;
      case HealthMetricType.temperature:
        return Icons.thermostat;
    }
  }

  /// Get the color for this metric type's status
  Color get statusColor {
    if (valueIsLow) return Colors.green;
    if (valueIsHigh) return Colors.orange;
    return Colors.grey;
  }

  bool get valueIsLow {
    final num? val = _parseValue();
    return val != null && val < 60;
  }

  bool get valueIsHigh {
    final num? val = _parseValue();
    return val != null && val > 100;
  }

  num? _parseValue() {
    // Try to parse the value string as a number
    // This is a simplified parser; in production use the actual value_num
    if (value == '—' || value.isEmpty) return null;
    try {
      return num.tryParse(value);
    } catch (_) {
      return null;
    }
  }
}