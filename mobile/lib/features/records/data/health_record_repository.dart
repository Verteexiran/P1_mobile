import 'package:sqflite/sqflite.dart';
import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';

enum RecordsOrder { newestFirst, oldestFirst }

/// The outcome of applying one `/sync/changes` server record.
enum ApplyServerRecord { matchedOurs, updated, inserted }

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

  /// M1: the executor the watermark store shares (same SQLite file).
  DatabaseExecutor get executorForM1 => _executor;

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

  /// F06: oldest pending rows first, bounded (the engine asks in batches).
  /// [excludeIds] skips records this run already rejected or failed; failed
  /// ones simply stay `pending` for the next run (never deleted, no loss).
  Future<List<HealthRecordLocal>> pendingBatch({
    required String ownerKey,
    Set<String> excludeIds = const <String>{},
    int limit = 100,
  }) async {
    final int safeLimit = limit.clamp(1, 500);
    final List<Object?> args = <Object?>[ownerKey];
    String exclude = '';
    if (excludeIds.isNotEmpty) {
      final String marks = List<String>.filled(
        excludeIds.length,
        '?',
      ).join(',');
      exclude = ' AND client_record_id NOT IN ($marks)';
      args.addAll(excludeIds);
    }
    final List<Map<String, Object?>> rows = await _executor.rawQuery(
      'SELECT * FROM ${LocalDatabase.tableRecords} '
      'WHERE owner_key = ? AND sync_state = "pending"$exclude '
      'ORDER BY measured_at_utc ASC, id ASC LIMIT ?',
      <Object?>[...args, safeLimit],
    );
    return rows.map(HealthRecordLocal.fromMap).toList();
  }

  /// F06: counts rows per `sync_state` (the sync card shows pending
  /// and rejected counts).
  Future<Map<SyncState, int>> countBySyncState({
    required String ownerKey,
  }) async {
    final List<Map<String, Object?>> rows = await _executor.rawQuery(
      'SELECT sync_state AS state, COUNT(*) AS total '
      'FROM ${LocalDatabase.tableRecords} '
      'WHERE owner_key = ? GROUP BY sync_state',
      <Object?>[ownerKey],
    );
    final Map<SyncState, int> counts = <SyncState, int>{
      SyncState.pending: 0,
      SyncState.synced: 0,
      SyncState.rejected: 0,
    };
    for (final Map<String, Object?> row in rows) {
      final SyncState state = SyncStateParsing.fromName(
        row['state'] as String?,
      );
      final Object? raw = row['total'];
      counts[state] = raw is int ? raw : (raw is num ? raw.toInt() : 0);
    }
    return counts;
  }

  /// Pending rows for [ownerKey] (sync card stub + F07 dashboard).
  Future<int> countPending({required String ownerKey}) async {
    final Map<SyncState, int> counts = await countBySyncState(
      ownerKey: ownerKey,
    );
    return counts[SyncState.pending] ?? 0;
  }

  /// M1: true when a row with this owner + client id already exists.
  ///
  /// The import service builds stable client ids (platform + record id or
  /// platform + metric + window), so a re-import hits the same id and is
  /// skipped — idempotent without unique-constraint exceptions.
  Future<bool> existsClientRecordId({
    required String ownerKey,
    required String clientRecordId,
  }) async {
    final List<Map<String, Object?>> rows = await _executor.query(
      LocalDatabase.tableRecords,
      columns: <String>['id'],
      where: 'owner_key = ? AND client_record_id = ?',
      whereArgs: <Object?>[ownerKey, clientRecordId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Rejected rows for [ownerKey] (sync card stub + F07 dashboard).
  Future<int> countRejected({required String ownerKey}) async {
    final Map<SyncState, int> counts = await countBySyncState(
      ownerKey: ownerKey,
    );
    return counts[SyncState.rejected] ?? 0;
  }

  /// F06: marks every row named in [clientRecordIds] as `synced`.
  Future<int> markSynced({
    required String ownerKey,
    required Set<String> clientRecordIds,
  }) => _markSet(ownerKey, clientRecordIds, SyncState.synced);

  /// F06: marks rows as `rejected` and keeps the machine reject `code`
  /// (`invalid_value`, `duplicate`, out-of-order entry, unknown source,
  /// invalid metric) with each row; English server sentences are never
  /// stored (rules.md 5). Rejected rows are kept, never deleted.
  Future<int> markRejected({
    required String ownerKey,
    required Map<String, String> reasonsByClientId,
  }) async {
    if (reasonsByClientId.isEmpty) return 0;
    final DateTime now = DateTime.now().toUtc();
    int total = 0;
    for (final MapEntry<String, String> entry in reasonsByClientId.entries) {
      total += await _executor.update(
        LocalDatabase.tableRecords,
        <String, Object?>{
          'sync_state': SyncState.rejected.name,
          'sync_reject_reason': entry.value,
          'updated_at_utc': now.millisecondsSinceEpoch,
        },
        where: 'owner_key = ? AND client_record_id = ?',
        whereArgs: <Object?>[ownerKey, entry.key],
      );
    }
    return total;
  }

  /// F06: applies one `/sync/changes` record idempotently and reports what
  /// happened. Matches in order: known `server_record_id`, the
  /// `server-<id>` fallback client id from an earlier delivery, the
  /// server-returned `client_record_id` (so a locally-saved row that was
  /// uploaded successfully re-links to its server counterpart instead of
  /// being inserted twice), then the backend dedup tuple (metric, measured_at,
  /// source key, source record id) of an identical row. Anything else is
  /// inserted; `delete` ops are ignored (the backend never emits them, per
  /// its own docs). Rows already linked to a different server id never
  /// tuple-match (they are different server rows).
  Future<ApplyServerRecord> applyServerRecord({
    required String ownerKey,
    required int serverId,
    required String metricType,
    double? valueNum,
    double? valueNumSecondary,
    String? valueText,
    String? unit,
    required DateTime measuredAtUtc,
    required String sourceKey,
    int? deviceId,
    String? sourceRecordId,
    String? extra,
    String? clientRecordId,
    required DateTime remoteCreatedAtUtc,
    required DateTime remoteUpdatedAtUtc,
  }) async {
    const String table = LocalDatabase.tableRecords;
    final Map<String, Object?> values = <String, Object?>{
      'metric_type': metricType,
      'value_num': valueNum,
      'value_num_secondary': valueNumSecondary,
      'value_text': valueText,
      'unit': unit,
      'measured_at_utc': measuredAtUtc.toUtc().millisecondsSinceEpoch,
      'source_key': sourceKey,
      'device_id': deviceId,
      'source_record_id': sourceRecordId,
      'extra': extra,
      'server_record_id': serverId,
      'sync_state': SyncState.synced.name,
      'sync_reject_reason': null,
      'updated_at_utc': remoteUpdatedAtUtc.toUtc().millisecondsSinceEpoch,
    };
    final List<Map<String, Object?>> byServer = await _executor.query(
      table,
      where: 'owner_key = ? AND server_record_id = ?',
      whereArgs: <Object?>[ownerKey, serverId],
      limit: 1,
    );
    if (byServer.isNotEmpty) {
      await _executor.update(
        table,
        values,
        where: 'id = ?',
        whereArgs: <Object?>[byServer.first['id']],
      );
      return ApplyServerRecord.updated;
    }
    final List<Map<String, Object?>> byClient = await _executor.query(
      table,
      where: 'owner_key = ? AND client_record_id = ?',
      whereArgs: <Object?>[ownerKey, 'server-$serverId'],
      limit: 1,
    );
    if (byClient.isNotEmpty) {
      await _executor.update(
        table,
        values,
        where: 'id = ?',
        whereArgs: <Object?>[byClient.first['id']],
      );
      return ApplyServerRecord.updated;
    }
    if (clientRecordId != null && clientRecordId.isNotEmpty) {
      final List<Map<String, Object?>> byOwnClient = await _executor.query(
        table,
        columns: <String>['id'],
        where: 'owner_key = ? AND client_record_id = ?',
        whereArgs: <Object?>[ownerKey, clientRecordId],
        limit: 1,
      );
      if (byOwnClient.isNotEmpty) {
        await _executor.update(
          table,
          values,
          where: 'id = ?',
          whereArgs: <Object?>[byOwnClient.first['id']],
        );
        return ApplyServerRecord.matchedOurs;
      }
    }
    final List<Map<String, Object?>> twins = await _executor.rawQuery(
      'SELECT * FROM $table WHERE owner_key = ? AND metric_type = ? '
      'AND measured_at_utc = ? AND source_key = ? '
      'AND (source_record_id = ? OR '
      '(source_record_id IS NULL AND ? IS NULL)) '
      'AND (server_record_id IS NULL OR server_record_id = ?) LIMIT 1',
      <Object?>[
        ownerKey,
        metricType,
        measuredAtUtc.toUtc().millisecondsSinceEpoch,
        sourceKey,
        sourceRecordId,
        sourceRecordId,
        serverId,
      ],
    );
    if (twins.isNotEmpty) {
      final HealthRecordLocal twin = HealthRecordLocal.fromMap(twins.first);
      if (_sameContent(
        twin,
        valueNum,
        valueNumSecondary,
        valueText,
        unit,
        sourceRecordId,
      )) {
        await _executor.update(
          table,
          values,
          where: 'id = ?',
          whereArgs: <Object?>[twin.id],
        );
        return ApplyServerRecord.matchedOurs;
      }
    }
    final DateTime now = DateTime.now().toUtc();
    await _executor.insert(table, <String, Object?>{
      'owner_key': ownerKey,
      'client_record_id': 'server-$serverId',
      ...values,
      'created_at_utc': remoteCreatedAtUtc.toUtc().millisecondsSinceEpoch,
      'updated_at_utc': now.millisecondsSinceEpoch,
    });
    return ApplyServerRecord.inserted;
  }

  /// Content equality for the dedup-tuple match above: the identity fields
  /// already matched in SQL, so only payload fields decide whether the
  /// incoming server row is the same measurement the phone holds.
  /// (`deviceId` and `extra` are server metadata, excluded on purpose.)
  bool _sameContent(
    HealthRecordLocal twin,
    double? valueNum,
    double? valueNumSecondary,
    String? valueText,
    String? unit,
    String? sourceRecordId,
  ) {
    return twin.valueNum == valueNum &&
        twin.valueNumSecondary == valueNumSecondary &&
        twin.valueText == valueText &&
        twin.unit == unit &&
        twin.sourceRecordId == sourceRecordId;
  }

  Future<int> _markSet(
    String ownerKey,
    Set<String> clientRecordIds,
    SyncState state,
  ) async {
    if (clientRecordIds.isEmpty) return 0;
    final DateTime now = DateTime.now().toUtc();
    final String marks = List<String>.filled(
      clientRecordIds.length,
      '?',
    ).join(',');
    return _executor.update(
      LocalDatabase.tableRecords,
      <String, Object?>{
        'sync_state': state.name,
        'sync_reject_reason': null,
        'updated_at_utc': now.millisecondsSinceEpoch,
      },
      where: 'owner_key = ? AND client_record_id IN ($marks)',
      whereArgs: <Object?>[ownerKey, ...clientRecordIds],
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
