/// M1: the real [PlatformHealthBridge] over the read-only [HealthBridge],
/// the import service, and the local records store.
///
/// This is the seam the connected-devices screen talks to: permission
/// status, one import action that feeds the existing sync pipeline, and
/// honest status reads (origin app unknown at the platform level, device
/// kind unknown unless brand rules match inside the import pipeline).
library;

import 'dart:async';

import 'package:flutter/services.dart';

import 'package:test_p1/core/features/health/health_bridge.dart';
import 'package:test_p1/core/features/health/health_import_service.dart';
import 'package:test_p1/core/features/health/health_import_service_impl.dart';
import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/platform_health_bridge.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';

/// Opens the OS settings page (where the health permission can be revoked).
/// Implemented in MainActivity.kt (Android) and AppDelegate.swift (iOS).
const MethodChannel kSystemSettingsChannel = MethodChannel(
  'test_p1/system_settings',
);

class HealthPlatformBridge implements PlatformHealthBridge {
  HealthPlatformBridge({
    required this.health,
    required this._imports,
    required this._records,
    required this._meta,
    required this.ownerStore,
    this.onImported,
  });

  /// The read-only M1 bridge (overridden with [FakeHealthBridge] in tests).
  final HealthBridge health;

  final Future<HealthImportService> _imports;
  final Future<HealthRecordRepository> _records;
  final Future<HealthImportStore> _meta;
  final RecordsOwnerStore ownerStore;

  /// Fired after a successful import so the existing sync pipeline uploads
  /// the new pending rows. Errors never propagate to the UI.
  final Future<void> Function()? onImported;

  @override
  HealthPlatform get platform => health.platform;

  Future<String?> _owner() async {
    final String? owner = await ownerStore.readOwner();
    if (owner == null || owner.isEmpty) return null;
    return owner;
  }

  @override
  Future<bool> isInstalled() async {
    final HealthAvailability availability = await health.availability();
    return availability != HealthAvailability.notInstalled &&
        availability != HealthAvailability.unsupported;
  }

  @override
  Future<HealthPermission> permissionStatus() async {
    final HealthAvailability availability = await health.availability();
    return switch (availability) {
      HealthAvailability.ready => HealthPermission.granted,
      HealthAvailability.needsPermission =>
        (await health.grantedMetrics()).isEmpty
            ? HealthPermission.denied
            : HealthPermission.partial,
      HealthAvailability.notInstalled => HealthPermission.notInstalled,
      HealthAvailability.unsupported => HealthPermission.unsupported,
    };
  }

  @override
  Future<HealthPermission> requestPermission() async {
    try {
      final bool ok = await health.requestPermissions(HealthMetrics.all);
      if (ok) return HealthPermission.granted;
      return await permissionStatus();
    } catch (_) {
      return HealthPermission.denied;
    }
  }

  @override
  Future<HealthImportResult> importData() async {
    try {
      final String? owner = await _owner();
      if (owner == null) {
        return const HealthImportResult(
          newRecordCount: 0,
          lastImportAt: null,
          error: 'signedOut',
        );
      }
      final HealthImportService service = await _imports;
      final HealthImportStatus status = await service.importNow(
        ownerKey: owner,
      );
      if (!status.ok) {
        return HealthImportResult(
          newRecordCount: 0,
          lastImportAt: null,
          error: status.errorCode ?? 'importFailed',
        );
      }
      final Future<void> Function()? trigger = onImported;
      if (trigger != null) {
        unawaited(trigger().catchError((_) {}));
      }
      return HealthImportResult(
        newRecordCount: status.insertedCount,
        lastImportAt: status.windowEndUtc,
      );
    } catch (_) {
      return const HealthImportResult(
        newRecordCount: 0,
        lastImportAt: null,
        error: 'importFailed',
      );
    }
  }

  @override
  Future<void> openSystemSettings() async {
    try {
      await kSystemSettingsChannel.invokeMethod<void>('open');
    } catch (_) {
      // Best-effort: some OEM skins expose no settings deep link.
    }
  }

  @override
  Future<DeviceKind> detectDeviceKind() async => DeviceKind.unknown;

  @override
  Future<List<String>> allowedDataTypes() => health.grantedMetrics();

  @override
  Future<DateTime?> lastImportTime() async {
    try {
      final String? owner = await _owner();
      if (owner == null) return null;
      final HealthImportStore store = await _meta;
      return await store.readWatermark(owner, platform);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<int> importedRecordCount() async {
    try {
      final String? owner = await _owner();
      if (owner == null) return 0;
      final HealthRecordRepository records = await _records;
      return await records.count(
        ownerKey: owner,
        filter: RecordsFilter(sourceKey: platformSourceKey(platform)),
      );
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<String?> originLabel() async => null;
}
