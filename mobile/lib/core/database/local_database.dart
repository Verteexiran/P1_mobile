import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Local-first SQLite store. The phone owns the full raw history and works
/// fully offline; F06 owns the sync worker that pushes and pulls it.
///
/// Versioned migrations: [dbVersion] bumps additively ([onUpgrade] only ever
/// creates tables or adds columns, never drops or renames).
class LocalDatabase {
  LocalDatabase._();

  /// App-wide singleton used by the running app.
  static final LocalDatabase instance = LocalDatabase._();

  /// Current schema version. Bump when [onUpgrade] gains a new step.
  static const int dbVersion = 5;

  /// F09: hidden reports deleted by the user, scoped per owner.
  /// Survives restart; never sent to the backend.
  static const String tableHiddenReports = 'hidden_reports';

  /// File name of the on-device database.
  static const String dbFileName = 'testp1.db';

  /// Table holding every health record the contract needs, plus local-only
  /// columns (`sync_state`, `client_record_id`, `owner_key`, F06:
  /// `server_record_id`, `sync_reject_reason`).
  static const String tableRecords = 'health_records';

  /// F06: small owner-scoped key/value store for sync bookkeeping
  /// (download cursor, last successful sync time). Never leaves the device.
  static const String tableSyncMeta = 'sync_meta';

  /// F09: offline cache of finished reports (`GET /reports/{id}` bodies).
  /// Keyed by the stable server id plus the owner key; only `ready` rows
  /// with a body are stored, never pending/running/failed.
  static const String tableReports = 'reports_cache';

  Database? _db;

  /// Opens (creating/migrating on first use) and caches the database.
  Future<DatabaseExecutor> get database async {
    final Database? cached = _db;
    if (cached != null) return cached;
    final String dir = await getApplicationDocumentsDirectory().then(
      (d) => d.path,
    );
    final String path = p.join(dir, dbFileName);
    final Database db = await openDatabase(
      path,
      version: dbVersion,
      onConfigure: onConfigure,
      onCreate: (Database db, int version) => createSchema(db),
      onUpgrade: onUpgrade,
    );
    _db = db;
    return db;
  }

  /// Test seam: inject an already-open executor (sqflite_common_ffi).
  // ignore: use_setters_to_change_properties
  void setTestExecutor(Database db) => _db = db;

  /// Test seam: drop the cached handle without touching the file.
  Future<void> resetForTest() async {
    _db = null;
  }

  /// Enables foreign keys on every connection (SQLite defaults them off).
  static Future<void> onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// v1 columns plus the F06 additions. Every contract field plus local-only
  /// columns: `owner_key` (per-user scoping), `client_record_id`
  /// (idempotency key the contract requires, unique per owner), `sync_state`
  /// (pending/synced/rejected), `server_record_id` (row id on the backend,
  /// used to apply `/sync/changes` upserts idempotently), `sync_reject_reason`
  /// (the machine `rejected[].code` kept with a rejected row). Timestamps are
  /// INTEGER msSinceEpoch UTC; the API/Jalali layers convert at the boundary.
  static Future<void> createSchema(DatabaseExecutor db) async {
    await db.execute('''
CREATE TABLE $tableRecords(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  owner_key TEXT NOT NULL,
  client_record_id TEXT NOT NULL,
  metric_type TEXT NOT NULL,
  value_num REAL NULL,
  value_num_secondary REAL NULL,
  value_text TEXT NULL,
  unit TEXT NULL,
  measured_at_utc INTEGER NOT NULL,
  source_key TEXT NOT NULL DEFAULT 'manual',
  device_id INTEGER NULL,
  source_record_id TEXT NULL,
  extra TEXT NULL,
  sync_state TEXT NOT NULL DEFAULT 'pending'
    CHECK(sync_state IN ('pending','synced','rejected')),
  server_record_id INTEGER NULL,
  sync_reject_reason TEXT NULL,
  created_at_utc INTEGER NOT NULL,
  updated_at_utc INTEGER NOT NULL,
  UNIQUE(owner_key, client_record_id)
)''');
    await db.execute(
      'CREATE INDEX idx_records_owner_measured ON $tableRecords'
      '(owner_key, measured_at_utc DESC, id DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_records_owner_metric ON $tableRecords'
      '(owner_key, metric_type)',
    );
    await db.execute(
      'CREATE INDEX idx_records_owner_source ON $tableRecords'
      '(owner_key, source_key)',
    );
    await db.execute(
      'CREATE INDEX idx_records_owner_server ON $tableRecords'
      '(owner_key, server_record_id)',
    );
    await db.execute('''
CREATE TABLE $tableSyncMeta(
  owner_key TEXT NOT NULL,
  meta_key TEXT NOT NULL,
  meta_value TEXT NULL,
  PRIMARY KEY(owner_key, meta_key)
)''');
    await db.execute('''
CREATE TABLE $tableReports(
  id INTEGER NOT NULL,
  owner_key TEXT NOT NULL,
  report_key TEXT NOT NULL,
  title TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'ready',
  body TEXT NULL,
  payload_json TEXT NULL,
  updated_at_utc INTEGER NOT NULL,
  PRIMARY KEY(id, owner_key)
)''');
    await db.execute(
      'CREATE INDEX idx_reports_owner_updated ON $tableReports'
      '(owner_key, updated_at_utc DESC, id DESC)',
    );
  }

  /// Additive migrations only. Each step assumes the schema of its
  /// predecessor and never rewrites an earlier one.
  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 1) {
      // First install: createSchema already builds the current (v2) schema.
      await createSchema(db);
    } else if (oldVersion < 2) {
      // v2 (F06): two new record columns, their index, and `sync_meta`.
      await db.execute(
        'ALTER TABLE $tableRecords ADD COLUMN server_record_id INTEGER NULL',
      );
      await db.execute(
        'ALTER TABLE $tableRecords ADD COLUMN sync_reject_reason TEXT NULL',
      );
      await db.execute(
        'CREATE INDEX idx_records_owner_server ON $tableRecords'
        '(owner_key, server_record_id)',
      );
      await db.execute('''
CREATE TABLE $tableSyncMeta(
  owner_key TEXT NOT NULL,
  meta_key TEXT NOT NULL,
  meta_value TEXT NULL,
  PRIMARY KEY(owner_key, meta_key)
)''');
    } else if (oldVersion < 3) {
      // v3 (F09): offline cache of finished reports.
      await db.execute('''
CREATE TABLE $tableReports(
  id INTEGER NOT NULL,
  owner_key TEXT NOT NULL,
  report_key TEXT NOT NULL,
  title TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'ready',
  body TEXT NULL,
  payload_json TEXT NULL,
  updated_at_utc INTEGER NOT NULL,
  PRIMARY KEY(id, owner_key)
)''');
      await db.execute(
        'CREATE INDEX idx_reports_owner_updated ON $tableReports'
        '(owner_key, updated_at_utc DESC, id DESC)',
      );
    } else if (oldVersion < 5) {
      // v5 (F11): collapse duplicate rows that sync re-inserted before the
      // client_record_id re-link fix. For each group of rows sharing the same
      // content fields (owner_key, metric_type, value_num, value_num_secondary,
      // value_text, unit, measured_at_utc, source_key, source_record_id),
      // keep the row linked to a server id if any (highest id wins as tiebreak),
      // otherwise keep the newest row (highest id). Delete the rest.
      // Rows that differ in any content field are never deleted.
      await db.execute('''
DELETE FROM $tableRecords
WHERE id NOT IN (
  SELECT id FROM (
    SELECT id,
      ROW_NUMBER() OVER (
        PARTITION BY owner_key, metric_type, value_num, value_num_secondary,
                     value_text, unit, measured_at_utc, source_key, source_record_id
        ORDER BY CASE WHEN server_record_id IS NOT NULL THEN 0 ELSE 1 END,
                 id DESC
      ) AS rn
    FROM $tableRecords
  ) WHERE rn = 1
)
''');
    }
  }

  /// Drops every local record (logout wipe: no leak to the next account).
  Future<int> deleteAll() async {
    final DatabaseExecutor db = await database;
    final int records = await db.delete(tableRecords);
    await db.delete(tableSyncMeta);
    await db.delete(tableReports);
    return records;
  }

  /// Drops one owner's rows only (records + sync bookkeeping + reports).
  Future<int> deleteForOwner(String ownerKey) async {
    final DatabaseExecutor db = await database;
    await db.delete(
      tableSyncMeta,
      where: 'owner_key = ?',
      whereArgs: <Object?>[ownerKey],
    );
    await db.delete(
      tableReports,
      where: 'owner_key = ?',
      whereArgs: <Object?>[ownerKey],
    );
    return db.delete(
      tableRecords,
      where: 'owner_key = ?',
      whereArgs: <Object?>[ownerKey],
    );
  }

  /// Closes the cached handle (tests / logout).
  Future<void> close() async {
    final Database? db = _db;
    _db = null;
    await db?.close();
  }
}
