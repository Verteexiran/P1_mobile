import 'package:sqflite/sqflite.dart';
import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';

enum RecordsOrder { newestFirst, oldestFirst }

class RecordsPage {
  const RecordsPage({
    required this.items,
    required this.total,
    required this.hasMore,
  });
  final List<HealthRecordLocal> items;
  final int total;
  final bool hasMore;
}

class RecordsFilter {
  const RecordsFilter({
    this.metricType,
    this.sourceKey,
    this.startUtc,
    this.endUtc,
  });
  final String? metricType;
  final String? sourceKey;
  final DateTime? startUtc;
  final DateTime? endUtc;
}

/// Local-only repository with hand-written SQL. Every read scopes by
/// owner first; logout wipes the table (see F05 report).
class HealthRecordRepository {
  HealthRecordRepository(this._executor);
  final DatabaseExecutor _executor;

  Future<HealthRecordLocal> create({
    required String ownerKey,
    required String clientRecordId,
    required String metricType,
    double? valueNum,
    double? valueNumSecondary,
    String? valueText,
    String? unit,
    required DateTime measuredAtUtc,
    String sourceKey = 'manual',
    int? deviceId,
    String? sourceRecordId,
    String? extra,
  }) async {
    final DateTime now = DateTime.now().toUtc();
    final HealthRecordLocal record = HealthRecordLocal(
      ownerKey: ownerKey,
      clientRecordId: clientRecordId,
      metricType: metricType,
      valueNum: valueNum,
      valueNumSecondary: valueNumSecondary,
      valueText: valueText,
      unit: unit,
      measuredAtUtc: measuredAtUtc.toUtc(),
      sourceKey: sourceKey,
      deviceId: deviceId,
      sourceRecordId: sourceRecordId,
      extra: extra,
      syncState: SyncState.pending,
      createdAtUtc: now,
      updatedAtUtc: now,
    );
    final int id = await _executor.insert(
      LocalDatabase.tableRecords,
      record.toMap(),
    );
    return record.copyWith(id: () => id);
  }

  Future<HealthRecordLocal?> getById({
    required String ownerKey,
    required int id,
  }) async {
    final List<Map<String, Object?>> rows = await _executor.query(
      LocalDatabase.tableRecords,
      where: 'owner_key = ? AND id = ?',
      whereArgs: <Object?>[ownerKey, id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return HealthRecordLocal.fromMap(rows.first);
  }

  Future<RecordsPage> list({
    required String ownerKey,
    RecordsFilter filter = const RecordsFilter(),
    int limit = 100,
    int offset = 0,
    RecordsOrder order = RecordsOrder.newestFirst,
  }) async {
    final int safeLimit = limit.clamp(1, 500);
    final int safeOffset = offset < 0 ? 0 : offset;
    final _Where where = _buildWhere(ownerKey, filter);
    final String dir = order == RecordsOrder.newestFirst ? 'DESC' : 'ASC';
    final List<Map<String, Object?>> rows = await _executor.rawQuery(
      'SELECT * FROM ${LocalDatabase.tableRecords} ${where.clause} '
      'ORDER BY measured_at_utc $dir, id $dir LIMIT ? OFFSET ?',
      <Object?>[...where.args, safeLimit, safeOffset],
    );
    final List<Map<String, Object?>> countRows = await _executor.rawQuery(
      'SELECT COUNT(*) AS total FROM ${LocalDatabase.tableRecords} ${where.clause}',
      where.args,
    );
    final Object? raw = countRows.isEmpty ? null : countRows.first['total'];
    final int total = raw is int ? raw : (raw is num ? raw.toInt() : 0);
    final List<HealthRecordLocal> items = rows
        .map(HealthRecordLocal.fromMap)
        .toList();
    return RecordsPage(
      items: items,
      total: total,
      hasMore: safeOffset + items.length < total,
    );
  }

  Future<int> count({
    required String ownerKey,
    RecordsFilter filter = const RecordsFilter(),
  }) async {
    final _Where where = _buildWhere(ownerKey, filter);
    final List<Map<String, Object?>> rows = await _executor.rawQuery(
      'SELECT COUNT(*) AS total FROM ${LocalDatabase.tableRecords} ${where.clause}',
      where.args,
    );
    if (rows.isEmpty) return 0;
    final Object? raw = rows.first['total'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return 0;
  }

  Future<int> deleteForOwner(String ownerKey) {
    return _executor.delete(
      LocalDatabase.tableRecords,
      where: 'owner_key = ?',
      whereArgs: <Object?>[ownerKey],
    );
  }

  _Where _buildWhere(String ownerKey, RecordsFilter filter) {
    final List<String> parts = <String>['owner_key = ?'];
    final List<Object?> args = <Object?>[ownerKey];
    if (filter.metricType != null && filter.metricType!.isNotEmpty) {
      parts.add('metric_type = ?');
      args.add(filter.metricType);
    }
    if (filter.sourceKey != null && filter.sourceKey!.isNotEmpty) {
      parts.add('source_key = ?');
      args.add(filter.sourceKey);
    }
    if (filter.startUtc != null) {
      parts.add('measured_at_utc >= ?');
      args.add(filter.startUtc!.toUtc().millisecondsSinceEpoch);
    }
    if (filter.endUtc != null) {
      parts.add('measured_at_utc <= ?');
      args.add(filter.endUtc!.toUtc().millisecondsSinceEpoch);
    }
    return _Where('WHERE ${parts.join(' AND ')}', args);
  }
}

class _Where {
  const _Where(this.clause, this.args);
  final String clause;
  final List<Object?> args;
}
