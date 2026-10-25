/// M1: providers for the health bridge + import service.
///
/// Layering: screen/widget -> controller -> [HealthImportService] ->
/// [HealthBridge] + [HealthRecordRepository]. Widgets never touch the
/// bridge or the database directly.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/features/health/fake_health_bridge.dart';
import 'package:test_p1/core/features/health/health_bridge.dart';
import 'package:test_p1/core/features/health/health_import_service.dart';
import 'package:test_p1/core/features/health/health_import_service_impl.dart';
import 'package:test_p1/core/features/health/health_package_bridge_impl.dart';
import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/health_providers.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_providers.dart';

export 'package:test_p1/core/features/health/health_providers.dart';

/// The M1 bridge. Production returns [HealthPackageBridge] (read-only over
/// the `health` package); tests override with [FakeHealthBridge].
final Provider<HealthBridge> healthBridgeProvider = Provider<HealthBridge>((
  Ref ref,
) {
  final HealthPlatform platform = ref.watch(healthPlatformProvider);
  return HealthPackageBridge(platform: platform);
});

/// Watermark store over the open database handle.
final Provider<Future<HealthImportStore>> healthImportStoreProvider =
    Provider<Future<HealthImportStore>>((Ref ref) async {
      final HealthRecordRepository records = await ref.watch(
        healthRecordRepositoryProvider,
      );
      return HealthImportStore(records.executorForM1);
    });

/// The M1 import service. Call [HealthImportService.importNow] from app
/// start, resume, or the UI action — never blocking the UI thread.
final Provider<Future<HealthImportService>> healthImportServiceProvider =
    Provider<Future<HealthImportService>>((Ref ref) async {
      final HealthBridge bridge = ref.watch(healthBridgeProvider);
      final HealthRecordRepository records = await ref.watch(
        healthRecordRepositoryProvider,
      );
      final HealthImportStore store = await ref.watch(
        healthImportStoreProvider,
      );
      return HealthImportService(
        bridge: bridge,
        records: records,
        store: store,
      );
    });
