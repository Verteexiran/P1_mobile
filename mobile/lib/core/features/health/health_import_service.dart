/// M1: import service — bridge reads -> aggregate -> local records.
///
/// Reads from a stored per-user watermark to now (first window: last 30
/// days). Builds a stable client id from platform + platform record id (or
/// the aggregation window for summaries) so re-imports are idempotent,
/// inserts as `pending` with provenance, then the existing sync uploads.
/// Watermarks advance per user. Failures surface as [HealthImportStatus],
/// never swallowed, never blocking the UI thread (callers await off-screen).
library;

import 'package:sqflite/sqflite.dart';
import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/core/features/health/health_platform.dart';

/// First import window when no watermark exists (Health Connect limits
/// history beyond ~30 days without the extra history permission).
const int kHealthImportDefaultWindowDays = 30;

/// Outcome of one import run, surfaced to the UI as status (never thrown).
class HealthImportStatus {
  const HealthImportStatus({
    required this.ok,
    required this.insertedCount,
    required this.skippedUnsupported,
    required this.windowStartUtc,
    required this.windowEndUtc,
    required this.perBrand,
    this.errorCode,
  });

  /// False when the bridge failed or permission is missing.
  final bool ok;

  /// New local rows inserted (pending, awaiting sync upload).
  final int insertedCount;

  /// Samples skipped for having no contract mapping.
  final int skippedUnsupported;

  /// Window that was read.
  final DateTime windowStartUtc;

  /// Window end (now).
  final DateTime windowEndUtc;

  /// Sample counts per resolved brand (for the future UI/debugging).
  final Map<WatchBrand, int> perBrand;

  /// Machine error code when !ok (`needs_permission`, `not_installed`,
  /// `unsupported`, `read_failed`).
  final String? errorCode;
}

/// Per-brand statistics kept for the UI (counts + last sample time).
class BrandImportStats {
  const BrandImportStats({required this.sampleCount, this.lastSampleAtUtc});

  final int sampleCount;
  final DateTime? lastSampleAtUtc;
}

/// Watermark + stats persistence for the import service.
class HealthImportStore {
  HealthImportStore(this._db);

  final DatabaseExecutor _db;

  static String watermarkKeyFor(HealthPlatform platform) =>
      'health_import_watermark:${platform.name}';

  static String statsKeyFor(HealthPlatform platform, WatchBrand brand) =>
      'health_import_stats:${platform.name}:${brand.name}';

  Future<DateTime?> readWatermark(
    String ownerKey,
    HealthPlatform platform,
  ) async {
    final List<Map<String, Object?>> rows = await _db.query(
      LocalDatabase.tableSyncMeta,
      columns: <String>['meta_value'],
      where: 'owner_key = ? AND meta_key = ?',
      whereArgs: <Object?>[ownerKey, watermarkKeyFor(platform)],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final Object? raw = rows.first['meta_value'];
    final int? ms = raw is int
        ? raw
        : raw is num
        ? raw.toInt()
        : int.tryParse(raw is String ? raw : '');
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  Future<void> writeWatermark(
    String ownerKey,
    HealthPlatform platform,
    DateTime atUtc,
  ) async {
    await _db.rawInsert(
      'INSERT OR REPLACE INTO ${LocalDatabase.tableSyncMeta}'
      '(owner_key, meta_key, meta_value) VALUES (?, ?, ?)',
      <Object?>[
        ownerKey,
        watermarkKeyFor(platform),
        atUtc.toUtc().millisecondsSinceEpoch.toString(),
      ],
    );
  }
}
