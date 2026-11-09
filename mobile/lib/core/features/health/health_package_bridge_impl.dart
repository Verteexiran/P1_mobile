/// M1: [HealthPackageBridge] implementation (part 2).
library;

import 'package:health/health.dart';
import 'package:test_p1/core/features/health/health_bridge.dart';
import 'package:test_p1/core/features/health/health_metric_mapping.dart';
import 'package:test_p1/core/features/health/health_package_bridge.dart'
    show typesForMetric, allM1Types, readAccessFor;
import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/health_sample.dart';
import 'package:test_p1/core/features/health/watch_brand_rules.dart';
import 'package:test_p1/core/features/health/watch_capabilities.dart';

/// Real bridge over the `health` package.
class HealthPackageBridge implements HealthBridge {
  HealthPackageBridge({Health? health, HealthPlatform? platform})
    : _health = health ?? Health() {
    _platform = platform;
  }

  final Health _health;
  HealthPlatform? _platform;
  bool _configured = false;

  @override
  HealthPlatform get platform => _platform ?? currentHealthPlatform();

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  @override
  Future<HealthAvailability> availability() async {
    if (platform == HealthPlatform.android) {
      try {
        final HealthConnectSdkStatus? status = await _health
            .getHealthConnectSdkStatus();
        if (status != HealthConnectSdkStatus.sdkAvailable) {
          return HealthAvailability.notInstalled;
        }
      } catch (_) {
        return HealthAvailability.notInstalled;
      }
    }
    try {
      await _ensureConfigured();
      final List<HealthDataType> types = allM1Types();
      final bool? granted = await _health.hasPermissions(
        types,
        permissions: readAccessFor(types),
      );
      if (granted == true) return HealthAvailability.ready;
      return HealthAvailability.needsPermission;
    } catch (_) {
      return HealthAvailability.needsPermission;
    }
  }

  @override
  Future<bool> requestPermissions(List<String> metrics) async {
    final List<HealthDataType> types = <HealthDataType>[
      for (final String m in metrics) ...typesForMetric(m),
    ];
    if (types.isEmpty) return false;
    try {
      await _ensureConfigured();
      final bool result = await _health.requestAuthorization(
        types,
        permissions: readAccessFor(types),
      );
      if (result) return true;
      // Partial grant: treat any granted type as success.
      final List<String> granted = await grantedMetrics();
      return granted.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<List<String>> grantedMetrics() async {
    final List<String> out = <String>[];
    try {
      await _ensureConfigured();
      for (final String metric in HealthMetrics.all) {
        final List<HealthDataType> types = typesForMetric(metric);
        if (types.isEmpty) continue;
        final bool? ok = await _health.hasPermissions(
          types,
          permissions: readAccessFor(types),
        );
        if (ok == true) out.add(metric);
      }
    } catch (_) {
      // A failed check reads as "nothing granted", never throws.
    }
    return out;
  }

  @override
  Future<List<RawHealthSample>> readSince(
    List<String> metrics,
    DateTime fromUtc,
    DateTime toUtc,
  ) async {
    final List<HealthDataType> types = <HealthDataType>[
      for (final String m in metrics) ...typesForMetric(m),
    ];
    if (types.isEmpty) return <RawHealthSample>[];
    await _ensureConfigured();
    final List<HealthDataPoint> points = await _health.getHealthDataFromTypes(
      types: types,
      startTime: fromUtc.toUtc(),
      endTime: toUtc.toUtc(),
    );
    final List<RawHealthSample> out = <RawHealthSample>[];
    for (final HealthDataPoint p in points) {
      final RawHealthSample? sample = toRawSample(p, platform);
      if (sample != null) out.add(sample);
    }
    return out;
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

/// Converts one platform point to one raw sample, or null when the value
/// is not numeric or the type has no contract mapping.
RawHealthSample? toRawSample(HealthDataPoint p, HealthPlatform platform) {
  final String platformType = p.type.name;
  final MetricMapping? mapping = metricMappingFor(platformType);
  if (mapping == null) return null;
  final Object rawValue = p.value;
  if (rawValue is! NumericHealthValue) return null;
  final double primary = rawValue.numericValue.toDouble();
  if (!primary.isFinite) return null;
  final WatchBrand brand = resolveWatchBrand(
    platform: platform,
    originId: p.sourceId,
    originLabel: p.sourceName,
    deviceManufacturer: null,
    deviceModel: p.deviceModel,
  );
  return RawHealthSample(
    platformRecordId: p.uuid,
    platformType: platformType,
    value: primary,
    unit: p.unitString,
    startTimeUtc: p.dateFrom.toUtc(),
    endTimeUtc: p.dateTo.toUtc(),
    originAppId: p.sourceId,
    originLabel: p.sourceName,
    deviceKind: brand == WatchBrand.unknown
        ? DeviceKindName.unknown
        : DeviceKindName.watch,
    deviceManufacturer: null,
    deviceModel: p.deviceModel,
  );
}
