/// M1: [HealthImportService] — watermark->now, aggregate, insert.
library;

import 'package:test_p1/core/features/health/health_aggregation.dart';
import 'package:test_p1/core/features/health/health_bridge.dart';
import 'package:test_p1/core/features/health/health_import_helpers.dart';
import 'package:test_p1/core/features/health/health_import_service.dart'
    show HealthImportStatus, HealthImportStore, kHealthImportDefaultWindowDays;
import 'package:test_p1/core/features/health/health_metric_mapping.dart';
import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/health_sample.dart';
import 'package:test_p1/core/features/health/watch_brand_rules.dart';
import 'package:test_p1/core/features/health/watch_capabilities.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';

/// The M1 import service.
class HealthImportService {
  HealthImportService({
    required this.bridge,
    required this.records,
    required this.store,
  });

  final HealthBridge bridge;
  final HealthRecordRepository records;
  final HealthImportStore store;

  /// Runs one import for [ownerKey]: watermark->now, aggregate, insert.
  Future<HealthImportStatus> importNow({
    required String ownerKey,
    DateTime? nowUtc,
    List<String>? metrics,
  }) async {
    final DateTime end = (nowUtc ?? DateTime.now().toUtc()).toUtc();
    final HealthAvailability availability = await bridge.availability();
    late final List<String> wanted;
    if (availability != HealthAvailability.ready) {
      // The store cannot be used at all.
      if (availability == HealthAvailability.notInstalled ||
          availability == HealthAvailability.unsupported) {
        return HealthImportStatus(
          ok: false,
          insertedCount: 0,
          skippedUnsupported: 0,
          windowStartUtc: end,
          windowEndUtc: end,
          perBrand: <WatchBrand, int>{},
          errorCode: availability.name,
        );
      }
      // needsPermission: sync only the types the user actually granted, so a
      // partial grant does not break the import. Nothing granted -> short-circuit.
      final List<String> granted = await bridge.grantedMetrics();
      if (granted.isEmpty) {
        return HealthImportStatus(
          ok: false,
          insertedCount: 0,
          skippedUnsupported: 0,
          windowStartUtc: end,
          windowEndUtc: end,
          perBrand: <WatchBrand, int>{},
          errorCode: availability.name,
        );
      }
      wanted = granted;
    } else {
      wanted = metrics ?? HealthMetrics.all;
    }
    final DateTime? watermark = await store.readWatermark(
      ownerKey,
      bridge.platform,
    );
    final DateTime start =
        watermark ??
        end.subtract(const Duration(days: kHealthImportDefaultWindowDays));
    List<RawHealthSample> samples;
    try {
      samples = await bridge.readSince(wanted, start, end);
    } catch (_) {
      return HealthImportStatus(
        ok: false,
        insertedCount: 0,
        skippedUnsupported: 0,
        windowStartUtc: start,
        windowEndUtc: end,
        perBrand: <WatchBrand, int>{},
        errorCode: 'read_failed',
      );
    }
    int skipped = 0;
    final List<RawHealthSample> mapped = <RawHealthSample>[];
    final Map<WatchBrand, int> perBrand = <WatchBrand, int>{};
    for (final RawHealthSample s in samples) {
      if (metricMappingFor(s.platformType) == null) {
        skipped++;
        continue;
      }
      mapped.add(s);
      final WatchBrand brand = resolveWatchBrand(
        platform: bridge.platform,
        originId: s.originAppId,
        originLabel: s.originLabel,
        deviceManufacturer: s.deviceManufacturer,
        deviceModel: s.deviceModel,
      );
      perBrand[brand] = (perBrand[brand] ?? 0) + 1;
    }
    final List<AggregatedRecord> rows = aggregateSamples(
      mapped,
      convert: convertSample,
    );
    int inserted = 0;
    for (final AggregatedRecord row in rows) {
      final RawHealthSample? probe = probeFor(mapped, row);
      final WatchBrand brand = probe == null
          ? WatchBrand.unknown
          : resolveWatchBrand(
              platform: bridge.platform,
              originId: probe.originAppId,
              originLabel: probe.originLabel,
              deviceManufacturer: probe.deviceManufacturer,
              deviceModel: probe.deviceModel,
            );
      if (watchCapabilityEntry(brand, bridge.platform).status ==
          BrandMatrixStatus.notPossibleOnPlatform) {
        continue;
      }
      final String clientId = stableClientId(bridge.platform, row, probe);
      final bool exists = await records.existsClientRecordId(
        ownerKey: ownerKey,
        clientRecordId: clientId,
      );
      if (exists) continue;
      await records.create(
        ownerKey: ownerKey,
        clientRecordId: clientId,
        metricType: row.metricKey,
        valueNum: row.valueNum,
        valueNumSecondary: row.valueNumSecondary,
        unit: row.unit,
        measuredAtUtc: row.measuredAtUtc,
        sourceKey: platformSourceKey(bridge.platform),
        sourceRecordId: probe?.platformRecordId,
        extra: provenanceExtra(bridge.platform, probe, brand, row),
      );
      inserted++;
    }
    await store.writeWatermark(ownerKey, bridge.platform, end);
    return HealthImportStatus(
      ok: true,
      insertedCount: inserted,
      skippedUnsupported: skipped,
      windowStartUtc: start,
      windowEndUtc: end,
      perBrand: perBrand,
    );
  }
}
