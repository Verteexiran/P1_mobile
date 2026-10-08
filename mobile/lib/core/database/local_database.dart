import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Local-first SQLite store. The phone owns the full raw history and works
/// fully offline; nothing here uploads (F06 owns the sync worker).
///
/// Versioned migrations: [dbVersion] bumps additively ([onUpgrade] only ever
/// creates tables or adds columns, never drops or renames).
class LocalDatabase {
  LocalDatabase._();

  /// App-wide singleton used by the running app.
  static final LocalDatabase instance = LocalDatabase._();

  /// Current schema version. Bump when [onUpgrade] gains a new step.
  static const int dbVersion = 1;

  /// File name of the on-device database.
  static const String dbFileName = 'testp1.db';

  /// Table holding every health record the contract needs, plus local-only
  /// columns (`sync_state`, `client_record_id`, `owner_key`).
  static const String tableRecords = 'health_records';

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

  /// v1 schema. Every contract field plus local-only columns:
  /// `owner_key` (per-user scoping), `client_record_id` (idempotency key the
  /// contract requires, unique per owner), `sync_state` (pending/synced/
  /// rejected). Timestamps are INTEGER msSinceEpoch UTC; the API/Jalali
  /// layers convert at the boundary.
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
  }

  /// Additive migrations only. v1 is the first version, so older handles
  /// just (re)create the schema; future versions add `if (oldVersion < N)`
  /// steps below without touching earlier ones.
  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 1) {
      await createSchema(db);
    }
    // Future: `if (oldVersion < 2) { await db.execute('ALTER TABLE ...'); }`
  }

  /// Drops every local record (logout wipe: no leak to the next account).
  Future<int> deleteAll() async {
    final DatabaseExecutor db = await database;
    return db.delete(tableRecords);
  }

  /// Drops one owner's rows only.
  Future<int> deleteForOwner(String ownerKey) async {
    final DatabaseExecutor db = await database;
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
