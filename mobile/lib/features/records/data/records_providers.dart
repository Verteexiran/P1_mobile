import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';

/// App-wide local database handle.
final Provider<LocalDatabase> localDatabaseProvider = Provider<LocalDatabase>(
  (Ref ref) => LocalDatabase.instance,
);

/// Local-only record repository over the open database handle.
/// Tests override [localDatabaseProvider] or this provider with an
/// in-memory/ffi executor.
final Provider<Future<HealthRecordRepository>> healthRecordRepositoryProvider =
    Provider<Future<HealthRecordRepository>>((Ref ref) async {
      final LocalDatabase db = ref.watch(localDatabaseProvider);
      final executor = await db.database;
      return HealthRecordRepository(executor);
    });
