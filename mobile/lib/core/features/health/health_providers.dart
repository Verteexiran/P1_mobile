/// Platform-agnostic providers for the health stack.
///
/// [healthPlatformProvider] is the seam widget tests override to exercise
/// every brand x OS combination; [platformHealthBridgeProvider] returns the
/// real adapter over the M1 read-only bridge + import service (tests
/// override it with a fake).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/health_import_providers.dart';
import 'package:test_p1/core/features/health/platform_health_bridge.dart';
import 'package:test_p1/core/features/health/platform_health_bridge_impl.dart';
import 'package:test_p1/core/features/sync/sync_controller.dart';
import 'package:test_p1/core/features/sync/sync_providers.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';

/// The current health platform. Overridden in widget tests to exercise every
/// brand x OS combination.
final healthPlatformProvider = Provider<HealthPlatform>(
  (ref) => currentHealthPlatform(),
);

/// The platform health bridge. Production wires the real M1 adapter; widget
/// tests override with a fake implementation.
final platformHealthBridgeProvider = Provider<PlatformHealthBridge>((Ref ref) {
  return HealthPlatformBridge(
    health: ref.read(healthBridgeProvider),
    imports: ref.read(healthImportServiceProvider),
    records: ref.read(healthRecordRepositoryProvider),
    meta: ref.read(healthImportStoreProvider),
    ownerStore: ref.read(recordsOwnerStoreProvider),
    onImported: () async {
      try {
        await ref
            .read(syncControllerProvider.notifier)
            .requestAuto(trigger: SyncRunTrigger.manual);
      } catch (_) {
        // Auto-sync must never break the health import.
      }
    },
  );
});
