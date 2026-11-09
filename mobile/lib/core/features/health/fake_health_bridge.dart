/// M1: fake bridge for unit/widget tests — no device, no platform APIs.
library;

import 'package:test_p1/core/features/health/health_bridge.dart';
import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/health_sample.dart';
import 'package:test_p1/core/features/health/watch_capabilities.dart';

/// In-memory [HealthBridge] driven entirely by test data.
class FakeHealthBridge implements HealthBridge {
  FakeHealthBridge({
    required this.platform,
    this.availabilityValue = HealthAvailability.ready,
    this.granted = const <String>[],
    this.samples = const <RawHealthSample>[],
    this.shouldFailReads = false,
  });

  @override
  final HealthPlatform platform;

  /// What [availability] returns.
  HealthAvailability availabilityValue;

  /// Metrics [grantedMetrics] reports.
  List<String> granted;

  /// Samples [readSince] filters by metric + window.
  List<RawHealthSample> samples;

  /// When true, [readSince] throws (failure-surfaces-as-status test).
  bool shouldFailReads;

  /// How many times [readSince] was called (matrix gate test).
  int readCallCount = 0;

  @override
  Future<HealthAvailability> availability() async => availabilityValue;

  @override
  Future<bool> requestPermissions(List<String> metrics) async {
    if (availabilityValue != HealthAvailability.ready &&
        availabilityValue != HealthAvailability.needsPermission) {
      return false;
    }
    granted = <String>[...metrics];
    if (availabilityValue == HealthAvailability.needsPermission) {
      availabilityValue = HealthAvailability.ready;
    }
    return true;
  }

  @override
  Future<List<String>> grantedMetrics() async => <String>[...granted];

  @override
  Future<List<RawHealthSample>> readSince(
    List<String> metrics,
    DateTime fromUtc,
    DateTime toUtc,
  ) async {
    readCallCount++;
    if (shouldFailReads) throw StateError('fake read failure');
    return <RawHealthSample>[
      for (final RawHealthSample s in samples)
        if (_metricOf(s) != null &&
            metrics.contains(_metricOf(s)) &&
            !s.startTimeUtc.isBefore(fromUtc) &&
            s.startTimeUtc.isBefore(toUtc))
          s,
    ];
  }

  /// Maps platform types to backend metric keys (mirrors the mapper).
  String? _metricOf(RawHealthSample s) {
    return switch (s.platformType) {
      'HEART_RATE' => 'heart_rate',
      'RESTING_HEART_RATE' => 'resting_heart_rate',
      'STEPS' => 'steps',
      'SLEEP_SESSION' => 'sleep',
      'BLOOD_OXYGEN' => 'spo2',
      'WEIGHT' => 'weight',
      'BODY_TEMPERATURE' => 'temperature',
      'BLOOD_PRESSURE_SYSTOLIC' => 'blood_pressure',
      'BLOOD_PRESSURE_DIASTOLIC' => 'blood_pressure',
      'BLOOD_GLUCOSE' => 'glucose',
      _ => null,
    };
  }

  @override
  BrandReadStatus brandStatus(WatchBrand brand) {
    final WatchCapabilityEntry entry = watchCapabilityEntry(brand, platform);
    return BrandReadStatus(
      brand: brand,
      available: entry.status != BrandMatrixStatus.notPossibleOnPlatform,
    );
  }
}

/// A [FakeHealthBridge] that refuses brand-blocked reads like the real one:
/// [readSince] still works (the gate lives in the import service), but
/// [readCallCount] lets tests assert the service skipped the call.
class GatedFakeBridge extends FakeHealthBridge {
  GatedFakeBridge({
    required super.platform,
    super.availabilityValue,
    super.granted,
    super.samples,
  });
}
