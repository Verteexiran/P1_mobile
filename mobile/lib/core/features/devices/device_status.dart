/// F06: the device registry contract consumed by the UI and the sync engine.
library;

import 'package:flutter/material.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';

/// The five device statuses the backend reports, with Farsi labels and
/// material icons for the devices screen.
enum DeviceStatus { neverSynced, synced, stale, error, unknown }

extension DeviceStatusParsing on DeviceStatus {
  /// Maps the backend string (`never_synced`, `synced`, `stale`, `error`,
  /// `unknown`) to the enum. Anything unexpected becomes `unknown` so a
  /// future backend status never crashes the UI.
  static DeviceStatus fromName(String? name) {
    if (name == null) return DeviceStatus.unknown;
    return switch (name) {
      'never_synced' => DeviceStatus.neverSynced,
      'synced' => DeviceStatus.synced,
      'stale' => DeviceStatus.stale,
      'error' => DeviceStatus.error,
      'unknown' => DeviceStatus.unknown,
      _ => DeviceStatus.unknown,
    };
  }
}

class DeviceStatusLabels {
  DeviceStatusLabels._();

  /// Farsi labels for the devices screen pill.
  static const Map<DeviceStatus, String> labels = {
    DeviceStatus.neverSynced: 'هیچ‌وقت همگام‌سازی نشده',
    DeviceStatus.synced: 'همگام‌سازی‌شده',
    DeviceStatus.stale: 'فرسوده',
    DeviceStatus.error: 'خطا',
    DeviceStatus.unknown: 'نآشکار',
  };

  /// Material icons (outlined) for the devices screen.
  static const Map<DeviceStatus, IconData> icons = {
    DeviceStatus.neverSynced: Icons.hourglass_empty,
    DeviceStatus.synced: Icons.check_circle_outlined,
    DeviceStatus.stale: Icons.access_time_outlined,
    DeviceStatus.error: Icons.error_outline,
    DeviceStatus.unknown: Icons.info_outline,
  };
}

/// Account-level status of the registered device: derived from the most
/// recent locally present record (if any) plus the last run result.
DeviceStatus accountDeviceStatus({
  required List<HealthRecordLocal> records,
  DeviceStatus? lastRunError,
}) {
  if (lastRunError != null) return DeviceStatus.error;
  if (records.isEmpty) return DeviceStatus.neverSynced;
  final List<HealthRecordLocal> withDevice = records
      .where((HealthRecordLocal r) => r.deviceId != null)
      .toList();
  if (withDevice.isEmpty) return DeviceStatus.neverSynced;
  withDevice.sort(
    (HealthRecordLocal a, HealthRecordLocal b) =>
        b.updatedAtUtc.compareTo(a.updatedAtUtc),
  );
  final int ageDays = DateTime.now()
      .toUtc()
      .difference(withDevice.first.updatedAtUtc)
      .inDays;
  return ageDays <= 7 ? DeviceStatus.synced : DeviceStatus.stale;
}

/// Machine status of one registered device, as the backend reports it.
/// Unknown names collapse to `unknown` so additive enum growth never
/// crashes the UI (frozen-contract rule).
class DeviceStatusInfo {
  const DeviceStatusInfo({required this.status, this.lastSeenAt});

  factory DeviceStatusInfo.fromJson(Map<String, Object?> json) {
    return DeviceStatusInfo(
      status: json['status'] as String? ?? 'unknown',
      lastSeenAt: _asDateTime(json['last_seen_at']),
    );
  }

  final String status;
  final DateTime? lastSeenAt;

  DeviceStatus get parsed => DeviceStatusParsing.fromName(status);

  static DateTime? _asDateTime(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}
