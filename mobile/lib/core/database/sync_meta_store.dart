/// F06: owner-scoped sync bookkeeping (docs/api/sync.md, §Meta).
///
/// Lives in the same SQLite file as the records — no secure storage, no
/// network. The worker never exposes these keys to the UI.
library;

import 'package:sqflite/sqflite.dart';

import 'package:test_p1/core/database/local_database.dart';

/// Keys inside [LocalDatabase.tableSyncMeta] (PK = (owner_key, meta_key)).
class SyncMetaKeys {
  SyncMetaKeys._();

  /// `client_id` the worker sent with its last upload (or null).
  static const String uploadBatchClientId = 'upload_batch_client_id';

  /// The time the last successful run completed (ms UTC since epoch).
  static const String lastSyncAt = 'last_sync_at';

  /// Download cursor for a health source: `download_cursor:manual`.
  static String downloadCursorFor(String sourceKey) =>
      'download_cursor:$sourceKey';
}

/// Persistence for the sync worker's bookkeeping. All values live in the
/// same SQLite file as the records — no secure storage, no network.
class SyncMetaStore {
  const SyncMetaStore({required this.database});

  final DatabaseExecutor database;

  /// The batch client id the worker sent with its last upload, or null.
  Future<String?> readUploadBatchClientId(String ownerKey) async =>
      _stringValue(
        await database.query(
          LocalDatabase.tableSyncMeta,
          columns: <String>['meta_value'],
          where: 'owner_key = ? AND meta_key = ?',
          whereArgs: <Object?>[ownerKey, SyncMetaKeys.uploadBatchClientId],
          limit: 1,
        ),
      );

  Future<void> writeUploadBatchClientId(
    String ownerKey,
    String clientId,
  ) async =>
      await _upsert(ownerKey, SyncMetaKeys.uploadBatchClientId, clientId);

  Future<void> deleteUploadBatchClientId(String ownerKey) async =>
      await database.delete(
        LocalDatabase.tableSyncMeta,
        where: 'owner_key = ? AND meta_key = ?',
        whereArgs: <Object?>[ownerKey, SyncMetaKeys.uploadBatchClientId],
      );

  /// The download cursor for [sourceKey] after the last pull, or null when
  /// the first page has never been fetched.
  Future<String?> readDownloadCursor(String ownerKey, String sourceKey) async =>
      _stringValue(
        await database.query(
          LocalDatabase.tableSyncMeta,
          columns: <String>['meta_value'],
          where: 'owner_key = ? AND meta_key = ?',
          whereArgs: <Object?>[
            ownerKey,
            SyncMetaKeys.downloadCursorFor(sourceKey),
          ],
          limit: 1,
        ),
      );

  Future<void> writeDownloadCursor(
    String ownerKey,
    String sourceKey,
    String? cursor,
  ) async {
    if (cursor == null || cursor.isEmpty) {
      return;
    }
    await _upsert(ownerKey, SyncMetaKeys.downloadCursorFor(sourceKey), cursor);
  }

  /// The time the last successful run completed (ms UTC since epoch),
  /// or null when the sync has never completed.
  Future<int?> readLastSyncAt(String ownerKey) async => _maybeInt(
    await database.query(
      LocalDatabase.tableSyncMeta,
      columns: <String>['meta_value'],
      where: 'owner_key = ? AND meta_key = ?',
      whereArgs: <Object?>[ownerKey, SyncMetaKeys.lastSyncAt],
      limit: 1,
    ),
  );

  Future<void> writeLastSyncAt(
    String ownerKey,
    int millisecondsSinceEpoch,
  ) async => await _upsert(
    ownerKey,
    SyncMetaKeys.lastSyncAt,
    millisecondsSinceEpoch.toString(),
  );

  /// Generic owner-scoped key/value. The sync card only uses cursor and
  /// last-sync; this is the seam for future meta (per-source flags, ...).
  Future<String?> readSyncMeta(String ownerKey, String key) async =>
      _stringValue(
        await database.query(
          LocalDatabase.tableSyncMeta,
          columns: <String>['meta_value'],
          where: 'owner_key = ? AND meta_key = ?',
          whereArgs: <Object?>[ownerKey, key],
          limit: 1,
        ),
      );

  Future<void> writeSyncMeta(String ownerKey, String key, String? value) async {
    if (value == null || value.isEmpty) {
      return;
    }
    await _upsert(ownerKey, key, value);
  }

  /// Inserts or replaces one meta row. Plain `update` is a silent no-op on a
  /// fresh install; upsert keeps the first sync working.
  Future<void> _upsert(String ownerKey, String key, String value) async {
    try {
      await database.rawInsert(
        'INSERT OR REPLACE INTO ${LocalDatabase.tableSyncMeta}'
        '(owner_key, meta_key, meta_value) VALUES (?, ?, ?)',
        <Object?>[ownerKey, key, value],
      );
    } catch (_) {
      final int changed = await database.update(
        LocalDatabase.tableSyncMeta,
        <String, Object?>{'meta_value': value},
        where: 'owner_key = ? AND meta_key = ?',
        whereArgs: <Object?>[ownerKey, key],
      );
      if (changed == 0) {
        await database.insert(LocalDatabase.tableSyncMeta, <String, Object?>{
          'owner_key': ownerKey,
          'meta_key': key,
          'meta_value': value,
        });
      }
    }
  }

  /// One row from `meta_value`: null when absent or not a string.
  static String? _stringValue(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) return null;
    final Object? value = rows.first['meta_value'];
    return value is String ? value : null;
  }

  /// One row from `meta_value`: null when absent or not an integer.
  static int? _maybeInt(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) {
      return null;
    }
    final Object? value = rows.first['meta_value'];
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    if (value is String) {
      return int.tryParse(value);
    }
    return null;
  }
}
