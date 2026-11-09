import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/features/health/health_models.dart';
import 'package:test_p1/features/repositories/health_record_repository.dart';

/// Provider for the health overview controller.
final healthOverviewControllerProvider =
    StateNotifierProvider<HealthOverviewController, HealthOverviewState>(
  (ref) => HealthOverviewController(ref.read healthRecordRepositoryProvider),
);

/// The current state of the health overview.
class HealthOverviewState {
  final String updatedAt;
  final List<HealthMetric> metrics;

  HealthOverviewState({
    this.updatedAt = 'Just now',
    required this.metrics,
  });

  HealthOverviewState copyWith({
    String? updatedAt,
    List<HealthMetric>? metrics,
  }) {
    return HealthOverviewState(
      updatedAt: updatedAt ?? this.updatedAt,
      metrics: metrics ?? this.metrics,
    );
  }
}

/// Controller for the health overview data.
class HealthOverviewController extends StateNotifier<HealthOverviewState> {
  final HealthRecordRepository? _recordsRepository;

  HealthOverviewController(this._recordsRepository)
      : state = HealthOverviewState(
          metrics: const <HealthMetric>[],
        );

  Future<void> loadData() async {
    await loadMetrics();
    // Update the "updated at" timestamp
    state = state.copyWith(
      updatedAt: 'Just now', // Will be enhanced with actual server time
    );
  }

  Future<void> loadMetrics() async {
    if (_recordsRepository == null) {
      state = state.copyWith(metrics: const <HealthMetric>[]);
      return;
    }

    // Load the last 7 days of health records and derive vitals metrics
    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 7));

    try {
      final records =
          await _recordsRepository!.listForUser(userId: 'current', start: start, end: now);

      final List<HealthMetric> metrics = _deriveMetrics(records, now);

      state = state.copyWith(metrics: metrics);
    } catch (_) {
      state = state.copyWith(metrics: const <HealthMetric>[]);
    }
  }

  /// Derive vitals metrics from the record list.
  List<HealthMetric> _deriveMetrics(
      List<HealthRecordLocal> records, DateTime now) {
    // Group records by metric type and calculate aggregates
    final metrics = <HealthMetric>[];

    // Define the metric types we care about
    final metricTypes = <String>['heart_rate', 'blood_pressure', 'glucose', 'weight', 'spo2', 'temperature'];

    for (final metricType in metricTypes) {
      final metricRecords =
          records.where((r) => r.metricType == metricType).toList();

      if (metricRecords.isEmpty) {
        // Add placeholder metric with "no data"
        metrics.add(HealthMetric(
          metricType: metricType,
          title: _metricTitle(metricType),
          value: '—',
          unit: _metricUnit(metricType),
          status: 'no_data',
        ));
        continue;
      }

      // Find the most recent reading
      final latest = metricRecords
          .reduce((curr, next) => curr.measuredAt.isAfter(next.measuredAt) ? curr : next);

      metrics.add(HealthMetric(
        metricType: metricType,
        title: _metricTitle(metricType),
        value: latest.valueNum != null
            ? latest.valueNum!.toStringAsFixed(1)
            : '—',
        unit: _metricUnit(metricType),
        status: _metricStatus(latest.valueNum),
      ));
    }

    return metrics;
  }

  String _metricTitle(String metricType) {
    switch (metricType) {
      case 'heart_rate':
        return 'Heart Rate';
      case 'blood_pressure':
        return 'Blood Pressure';
      case 'glucose':
        return 'Glucose';
      case 'weight':
        return 'Weight';
      case 'spo2':
        return 'SpO2';
      case 'temperature':
        return 'Temperature';
      default:
        return metricType;
    }
  }

  String _metricUnit(String metricType) {
    switch (metricType) {
      case 'heart_rate':
        return 'bpm';
      case 'blood_pressure':
        return 'mmHg';
      case 'glucose':
        return 'mg/dL';
      case 'weight':
        return 'kg';
      case 'spo2':
        return '%';
      case 'temperature':
        return '°C';
      default:
        return '';
    }
  }

  String? _metricStatus(double? value) {
    if (value == null) return 'no_data';
    // Simple status logic
    if (value < 60) return 'low';
    if (value > 100) return 'high';
    return 'normal';
  }
}

/// Health metric model for the overview grid.
class HealthMetric {
  final String metricType;
  final String title;
  final String value;
  final String? unit;
  final String? status;

  HealthMetric({
    required this.metricType,
    required this.title,
    required this.value,
    required this.unit,
    required this.status,
  });
}