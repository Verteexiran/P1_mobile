/// F09: offline cache of finished reports (docs/api/reports.md §4:
/// persist finished reports locally for offline reading; `id` is stable).
///
/// Only `ready` reports with a non-null body are stored. Pending, running
/// and failed rows are never readable offline — the detail screen shows
/// the "not ready" state instead.
library;

import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/core/features/reports/report_dtos.dart';
import 'package:test_p1/core/features/reports/report_status.dart';

/// One cached finished report, scoped by owner.
class CachedReport {
  const CachedReport({
    required this.id,
    required this.key,
    required this.title,
    required this.status,
    required this.body,
    this.payloadJson,
    required this.updatedAtUtc,
  });

  final int id;
  final String key;
  final String title;
  final ReportStatus status;
  final String body;
  final String? payloadJson;
  final int updatedAtUtc;

  Map<String, Object?>? get payload {
    final String? raw = payloadJson;
    if (raw == null || raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is Map) {
        final Map<String, Object?> out = <String, Object?>{};
        for (final MapEntry<dynamic, dynamic> e in decoded.entries) {
          out[e.key.toString()] = e.value;
        }
        return out;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  ReportReadDto toReadDto() {
    return ReportReadDto(
      id: id,
      key: key,
      title: title,
      status: status,
      createdAt: '',
      updatedAt: '',
      body: body,
      payload: payload,
    );
  }
}

/// SQLite persistence for finished reports.
class ReportCache {
  const ReportCache(this.database);

  final DatabaseExecutor database;

  /// Stores a finished report. No-op unless `ready` with a body.
  Future<void> upsertFinished({
    required String ownerKey,
    required ReportReadDto report,
  }) async {
    if (report.status != ReportStatus.ready) return;
    final String? body = report.body;
    if (body == null) return;
    await database.insert(LocalDatabase.tableReports, <String, Object?>{
      'id': report.id,
      'owner_key': ownerKey,
      'report_key': report.key,
      'title': report.title,
      'status': 'ready',
      'body': body,
      'payload_json': report.payloadJson,
      'updated_at_utc': DateTime.now().toUtc().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Stores list metadata as title/key rows without a body so the list
  /// screen can render offline. Body lookups still miss until fetched.
  Future<void> upsertMetadata({
    required String ownerKey,
    required List<ReportMetadataDto> items,
  }) async {
    for (final ReportMetadataDto item in items) {
      final List<Map<String, Object?>> existing = await database.query(
        LocalDatabase.tableReports,
        columns: <String>['body'],
        where: 'id = ? AND owner_key = ?',
        whereArgs: <Object?>[item.id, ownerKey],
        limit: 1,
      );
      if (existing.isNotEmpty) continue;
      await database.insert(LocalDatabase.tableReports, <String, Object?>{
        'id': item.id,
        'owner_key': ownerKey,
        'report_key': item.key,
        'title': item.title,
        'status': item.status.name,
        'body': null,
        'payload_json': null,
        'updated_at_utc': DateTime.now().toUtc().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<CachedReport?> getForOwner(String ownerKey, int id) async {
    final List<Map<String, Object?>> rows = await database.query(
      LocalDatabase.tableReports,
      where: 'id = ? AND owner_key = ?',
      whereArgs: <Object?>[id, ownerKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final Map<String, Object?> row = rows.first;
    final Object? body = row['body'];
    if (body is! String || body.isEmpty) return null;
    return CachedReport(
      id: (row['id'] as num?)?.toInt() ?? id,
      key: row['report_key'] as String? ?? '',
      title: row['title'] as String? ?? '',
      status: ReportStatusParsing.fromName(row['status'] as String?),
      body: body,
      payloadJson: row['payload_json'] as String?,
      updatedAtUtc: (row['updated_at_utc'] as num?)?.toInt() ?? 0,
    );
  }

  /// Removes a report from the phone local cache (server copy kept).
  Future<void> deleteForOwner({
    required String ownerKey,
    required int id,
  }) async {
    await database.delete(
      LocalDatabase.tableReports,
      where: 'id = ? AND owner_key = ?',
      whereArgs: <Object?>[id, ownerKey],
    );
  }

  Future<List<CachedReport>> listForOwner(String ownerKey) async {
    final List<Map<String, Object?>> rows = await database.query(
      LocalDatabase.tableReports,
      where: 'owner_key = ?',
      whereArgs: <Object?>[ownerKey],
      orderBy: 'updated_at_utc DESC, id DESC',
    );
    final List<CachedReport> out = <CachedReport>[];
    for (final Map<String, Object?> row in rows) {
      final Object? body = row['body'];
      if (body is! String || body.isEmpty) continue;
      out.add(
        CachedReport(
          id: (row['id'] as num?)?.toInt() ?? 0,
          key: row['report_key'] as String? ?? '',
          title: row['title'] as String? ?? '',
          status: ReportStatusParsing.fromName(row['status'] as String?),
          body: body,
          payloadJson: row['payload_json'] as String?,
          updatedAtUtc: (row['updated_at_utc'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return out;
  }
}
