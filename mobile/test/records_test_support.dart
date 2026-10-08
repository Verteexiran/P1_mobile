import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test_p1/core/database/local_database.dart';

/// Opens a fresh in-memory database with the production schema callbacks.
///
/// F05 uses `sqflite_common_ffi` in tests because the real `sqflite`
/// plugin needs a device/emulator; the ffi factory runs the exact same
/// `onCreate`/`onUpgrade` SQL on the host, so schema and migrations are
/// verified without a phone.
///
/// The no-isolate variant is required inside `testWidgets`: widget tests
/// run under FakeAsync, where the background-isolate query replies never
/// arrive and `pumpAndSettle` hangs on the loading spinner forever.
Future<Database> openRecordsTestDb() async {
  sqfliteFfiInit();
  return databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: LocalDatabase.dbVersion,
      onConfigure: LocalDatabase.onConfigure,
      onCreate: (Database db, int version) => LocalDatabase.createSchema(db),
      onUpgrade: LocalDatabase.onUpgrade,
    ),
  );
}
