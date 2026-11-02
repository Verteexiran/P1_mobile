import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/features/reports/data/weekly_report_loader.dart';
import 'package:test_p1/features/reports/domain/weekly_report.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';

import '../records_test_support.dart';

final DateTime fixedNow = DateTime.utc(2026, 11, 1, 12);

final weeklyReportProvider = Provider<Future<WeeklyReportResult>>((ref) async {
  return loadWeeklyReport(ref, now: fixedNow);
});

void main() {
  late Database db;
  late InMemoryRecordsOwnerStore ownerStore;

  setUp(() async {
    db = await openRecordsTestDb();
    ownerStore = InMemoryRecordsOwnerStore();
  });

  tearDown(() async {
    await db.close();
  });

  ProviderContainer makeContainer({bool ownerKeySet = false}) {
    if (ownerKeySet) {
      ownerStore.setOwner('owner-key');
    }
    return ProviderContainer(
      overrides: [
        recordsOwnerStoreProvider.overrideWithValue(ownerStore),
        healthRecordRepositoryProvider.overrideWith(
          (Ref ref) async => HealthRecordRepository(db),
        ),
      ],
    );
  }

  test('no owner key stored: reason is no_records', () async {
    final container = makeContainer(ownerKeySet: false);
    try {
      final result = await container.read(weeklyReportProvider);
      expect(result.reason, 'no_records');
    } finally {
      container.dispose();
    }
  });

  test('pagination: 150 records all counted', () async {
    final container = makeContainer(ownerKeySet: true);
    try {
      final repo = HealthRecordRepository(db);
      for (int i = 0; i < 150; i++) {
        await repo.create(
          ownerKey: 'owner-key',
          clientRecordId: 'id-$i',
          metricType: 'heart_rate',
          valueNum: 72.0,
          unit: 'bpm',
          measuredAtUtc: fixedNow.subtract(const Duration(hours: 1)),
        );
      }
      final result = await container.read(weeklyReportProvider);
      expect(result.blocks.single.count, 150);
    } finally {
      container.dispose();
    }
  });

  test('window: only in-window record counted', () async {
    final container = makeContainer(ownerKeySet: true);
    try {
      final repo = HealthRecordRepository(db);
      await repo.create(
        ownerKey: 'owner-key',
        clientRecordId: 'old-id',
        metricType: 'heart_rate',
        valueNum: 72.0,
        unit: 'bpm',
        measuredAtUtc: fixedNow.subtract(const Duration(days: 8)),
      );
      await repo.create(
        ownerKey: 'owner-key',
        clientRecordId: 'recent-id',
        metricType: 'heart_rate',
        valueNum: 72.0,
        unit: 'bpm',
        measuredAtUtc: fixedNow.subtract(const Duration(hours: 1)),
      );
      final result = await container.read(weeklyReportProvider);
      expect(result.blocks.single.count, 1);
    } finally {
      container.dispose();
    }
  });

  test('duplicates: same clientRecordId counted once', () async {
    final container = makeContainer(ownerKeySet: true);
    try {
      final repo = HealthRecordRepository(db);
      await repo.create(
        ownerKey: 'owner-key',
        clientRecordId: 'dup-id',
        metricType: 'heart_rate',
        valueNum: 72.0,
        unit: 'bpm',
        measuredAtUtc: fixedNow.subtract(const Duration(hours: 1)),
      );
      try {
        await repo.create(
          ownerKey: 'owner-key',
          clientRecordId: 'dup-id',
          metricType: 'heart_rate',
          valueNum: 80.0,
          unit: 'bpm',
          measuredAtUtc: fixedNow.subtract(const Duration(hours: 2)),
        );
      } on DatabaseException {
        // UNIQUE constraint on (owner_key, client_record_id) prevents duplicates
      }
      final result = await container.read(weeklyReportProvider);
      expect(result.blocks.single.count, 1);
    } finally {
      container.dispose();
    }
  });
}
