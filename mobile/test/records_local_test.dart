import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/records_validators.dart';

import 'records_test_support.dart';

void main() {
  late Database db;
  late HealthRecordRepository repo;

  setUp(() async {
    db = await openRecordsTestDb();
    repo = HealthRecordRepository(db);
  });

  tearDown(() async {
    await LocalDatabase.instance.resetForTest();
    await db.close();
  });

  Future<HealthRecordLocal> insert({
    required String owner,
    required String clientId,
    String metric = 'heart_rate',
    double? value = 72,
    double? secondary,
    String? unit = 'bpm',
    DateTime? at,
    String source = 'manual',
  }) {
    return repo.create(
      ownerKey: owner,
      clientRecordId: clientId,
      metricType: metric,
      valueNum: value,
      valueNumSecondary: secondary,
      unit: unit,
      measuredAtUtc: at ?? DateTime.utc(2026, 1, 10, 8),
      sourceKey: source,
    );
  }

  group('schema (v1)', () {
    test('creates the records table and the three owner indexes', () async {
      final List<Map<String, Object?>> tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
        <Object?>[LocalDatabase.tableRecords],
      );
      expect(tables, hasLength(1));

      final List<Map<String, Object?>> indexes = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index' "
        "AND tbl_name = ? AND name LIKE 'idx_records_%'",
        <Object?>[LocalDatabase.tableRecords],
      );
      expect(
        indexes.map((Map<String, Object?> r) => r['name']).toList(),
        <String>[
          'idx_records_owner_measured',
          'idx_records_owner_metric',
          'idx_records_owner_source',
          'idx_records_owner_server',
        ],
      );
    });

    test('reports the version the app expects', () async {
      expect(await db.getVersion(), LocalDatabase.dbVersion);
    });

    test('rejects an unknown sync_state (CHECK constraint)', () async {
      expect(
        () => db.insert(LocalDatabase.tableRecords, <String, Object?>{
          'owner_key': 'u1',
          'client_record_id': 'c1',
          'metric_type': 'weight',
          'measured_at_utc': 0,
          'sync_state': 'uploading',
          'created_at_utc': 0,
          'updated_at_utc': 0,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('create + getById', () {
    test('round-trips every stored field verbatim and pending state', () async {
      final DateTime at = DateTime.utc(2026, 3, 1, 9, 30);
      final HealthRecordLocal row = await insert(
        owner: 'user-a',
        clientId: 'client-1',
        metric: 'blood_pressure',
        value: 120,
        secondary: 80,
        unit: 'mmHg',
        at: at,
      );

      expect(row.id, isNotNull);
      expect(row.syncState, SyncState.pending);
      expect(row.sourceKey, 'manual');
      expect(row.unit, 'mmHg');

      final HealthRecordLocal? read = await repo.getById(
        ownerKey: 'user-a',
        id: row.id!,
      );
      expect(read, isNotNull);
      expect(read!.metricType, 'blood_pressure');
      expect(read.valueNum, 120.0);
      expect(read.valueNumSecondary, 80.0);
      expect(
        read.measuredAtUtc.millisecondsSinceEpoch,
        at.millisecondsSinceEpoch,
      );
      expect(read.ownerKey, 'user-a');
      expect(read.clientRecordId, 'client-1');
    });

    test('never reads another owner row by id', () async {
      final HealthRecordLocal row = await insert(
        owner: 'user-a',
        clientId: 'c1',
      );
      expect(await repo.getById(ownerKey: 'user-b', id: row.id!), isNull);
    });

    test('client id is unique per owner (idempotency key)', () async {
      await insert(owner: 'user-a', clientId: 'dup');
      // Same id under a different owner is fine (uniqueness is per owner).
      await insert(owner: 'user-b', clientId: 'dup');
      expect(
        () => insert(owner: 'user-a', clientId: 'dup'),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('list + paging', () {
    test('newest first by measured_at, then id', () async {
      final DateTime base = DateTime.utc(2026, 1, 1);
      for (int i = 0; i < 5; i++) {
        await insert(
          owner: 'u',
          clientId: 'c$i',
          value: (60 + i).toDouble(),
          at: base.add(Duration(hours: i)),
        );
      }
      final RecordsPage page = await repo.list(ownerKey: 'u');
      expect(page.total, 5);
      expect(page.hasMore, isFalse);
      expect(page.items.first.valueNum, 64.0); // newest hour last inserted
      expect(page.items.last.valueNum, 60.0);
    });

    test('oldest first when asked', () async {
      final DateTime base = DateTime.utc(2026, 1, 1);
      for (int i = 0; i < 3; i++) {
        await insert(
          owner: 'u',
          clientId: 'c$i',
          value: (60 + i).toDouble(),
          at: base.add(Duration(hours: i)),
        );
      }
      final RecordsPage page = await repo.list(
        ownerKey: 'u',
        order: RecordsOrder.oldestFirst,
      );
      expect(page.items.first.valueNum, 60.0);
    });

    test('pages 50 at a time with total and hasMore', () async {
      final DateTime base = DateTime.utc(2026, 1, 1);
      for (int i = 0; i < 120; i++) {
        await insert(
          owner: 'u',
          clientId: 'c$i',
          at: base.add(Duration(hours: i)),
        );
      }
      final RecordsPage first = await repo.list(ownerKey: 'u', limit: 50);
      expect(first.items, hasLength(50));
      expect(first.total, 120);
      expect(first.hasMore, isTrue);

      final RecordsPage last = await repo.list(
        ownerKey: 'u',
        limit: 50,
        offset: 100,
      );
      expect(last.items, hasLength(20));
      expect(last.total, 120);
      expect(last.hasMore, isFalse);
    });

    test('limit is clamped to 1..500', () async {
      final DateTime base = DateTime.utc(2026, 1, 1);
      for (int i = 0; i < 505; i++) {
        await insert(
          owner: 'u',
          clientId: 'c$i',
          at: base.add(Duration(minutes: i)),
        );
      }
      final RecordsPage capped = await repo.list(ownerKey: 'u', limit: 9999);
      expect(capped.items, hasLength(500));
      expect(capped.hasMore, isTrue);
      final RecordsPage zero = await repo.list(ownerKey: 'u', limit: 0);
      expect(zero.items, hasLength(1));
    });
  });

  group('filters', () {
    test('metric, source and inclusive date range', () async {
      final DateTime day1 = DateTime.utc(2026, 2, 1, 12);
      final DateTime day2 = DateTime.utc(2026, 2, 2, 12);
      await insert(owner: 'u', clientId: 'a', metric: 'heart_rate', at: day1);
      await insert(
        owner: 'u',
        clientId: 'b',
        metric: 'weight',
        unit: 'kg',
        value: 70,
        at: day1,
      );
      await insert(
        owner: 'u',
        clientId: 'c',
        metric: 'glucose',
        unit: 'mg/dL',
        at: day2,
        source: 'device',
      );

      final RecordsPage byMetric = await repo.list(
        ownerKey: 'u',
        filter: const RecordsFilter(metricType: 'weight'),
      );
      expect(byMetric.total, 1);
      expect(byMetric.items.single.metricType, 'weight');

      final RecordsPage bySource = await repo.list(
        ownerKey: 'u',
        filter: const RecordsFilter(sourceKey: 'device'),
      );
      expect(bySource.total, 1);
      expect(bySource.items.single.sourceKey, 'device');

      final RecordsPage byRange = await repo.list(
        ownerKey: 'u',
        filter: RecordsFilter(startUtc: day1, endUtc: day1),
      );
      expect(byRange.total, 2);
    });
  });

  group('per-owner isolation and wipes', () {
    test('owners never see each other rows', () async {
      await insert(owner: 'user-a', clientId: 'a1', value: 60);
      await insert(owner: 'user-a', clientId: 'a2', value: 61);
      await insert(owner: 'user-b', clientId: 'b1', value: 70);

      final RecordsPage a = await repo.list(ownerKey: 'user-a');
      final RecordsPage b = await repo.list(ownerKey: 'user-b');
      expect(a.total, 2);
      expect(b.total, 1);
      expect(
        a.items.every((HealthRecordLocal r) => r.ownerKey == 'user-a'),
        isTrue,
      );
      expect(await repo.count(ownerKey: 'user-a'), 2);
    });

    test('deleteForOwner removes only that owner', () async {
      await insert(owner: 'user-a', clientId: 'a1');
      await insert(owner: 'user-b', clientId: 'b1');
      await repo.deleteForOwner('user-a');
      expect(await repo.count(ownerKey: 'user-a'), 0);
      expect(await repo.count(ownerKey: 'user-b'), 1);
    });

    test('logout wipe (LocalDatabase.deleteAll) empties the table', () async {
      await insert(owner: 'user-a', clientId: 'a1');
      await insert(owner: 'user-b', clientId: 'b1');
      LocalDatabase.instance.setTestExecutor(db);
      final int removed = await LocalDatabase.instance.deleteAll();
      expect(removed, 2);
      expect(await repo.count(ownerKey: 'user-a'), 0);
      expect(await repo.count(ownerKey: 'user-b'), 0);
    });
  });

  group('applyServerRecord client_record_id re-link (F11)', () {
    final DateTime recordedAt = DateTime.utc(2026, 1, 10, 8, 0, 0);

    test('server-returned client_record_id matches existing local row: updates in place, no duplicate', () async {
      await repo.create(
        ownerKey: 'u',
        clientRecordId: 'abc-123-4f05-manual-local',
        metricType: 'heart_rate',
        valueNum: 72,
        unit: 'bpm',
        measuredAtUtc: recordedAt,
        sourceKey: 'manual',
      );

      final ApplyServerRecord result = await repo.applyServerRecord(
        ownerKey: 'u',
        serverId: 9001,
        metricType: 'heart_rate',
        valueNum: 72,
        valueNumSecondary: null,
        valueText: null,
        unit: 'bpm',
        measuredAtUtc: recordedAt,
        sourceKey: 'manual',
        sourceRecordId: null,
        extra: null,
        clientRecordId: 'abc-123-4f05-manual-local',
        remoteCreatedAtUtc: recordedAt,
        remoteUpdatedAtUtc: recordedAt,
      );

      expect(result, ApplyServerRecord.matchedOurs);

      final RecordsPage page = await repo.list(ownerKey: 'u');
      expect(page.items, hasLength(1));
      expect(page.items.single.syncState, SyncState.synced);
      expect(page.items.single.serverRecordId, 9001);
      expect(page.items.single.clientRecordId, 'abc-123-4f05-manual-local');
    });

    test('server-returned client_record_id missing: falls back to dedup tuple (no regression)', () async {
      await repo.create(
        ownerKey: 'u',
        clientRecordId: 'local-gen-id',
        metricType: 'heart_rate',
        valueNum: 72,
        unit: 'bpm',
        measuredAtUtc: recordedAt,
        sourceKey: 'manual',
        sourceRecordId: null,
      );

      final ApplyServerRecord result = await repo.applyServerRecord(
        ownerKey: 'u',
        serverId: 9002,
        metricType: 'heart_rate',
        valueNum: 72,
        valueNumSecondary: null,
        valueText: null,
        unit: 'bpm',
        measuredAtUtc: recordedAt,
        sourceKey: 'manual',
        sourceRecordId: null,
        extra: null,
        clientRecordId: null,
        remoteCreatedAtUtc: recordedAt,
        remoteUpdatedAtUtc: recordedAt,
      );

      expect(result, ApplyServerRecord.matchedOurs);

      final RecordsPage page = await repo.list(ownerKey: 'u');
      expect(page.items, hasLength(1));
      expect(page.items.single.syncState, SyncState.synced);
    });

    test(
      'server-returned client_record_id with no local match: inserts new row',
      () async {
        final ApplyServerRecord result = await repo.applyServerRecord(
          ownerKey: 'u',
          serverId: 9003,
          metricType: 'heart_rate',
          valueNum: 80,
          valueNumSecondary: null,
          valueText: null,
          unit: 'bpm',
          measuredAtUtc: recordedAt,
          sourceKey: 'manual',
          sourceRecordId: null,
          extra: null,
          clientRecordId: 'server-9003',
          remoteCreatedAtUtc: recordedAt,
          remoteUpdatedAtUtc: recordedAt,
        );

        expect(result, ApplyServerRecord.inserted);

        final RecordsPage page = await repo.list(ownerKey: 'u');
        expect(page.items, hasLength(1));
        expect(page.items.single.clientRecordId, 'server-9003');
        expect(page.items.single.serverRecordId, 9003);
      },
    );
  });

  group('v5 migration: collapse duplicate rows (F11)', () {
    final DateTime at = DateTime.utc(2026, 1, 10, 8);

    test(
      'removes exact-content duplicates, keeps row with server_record_id',
      () async {
        await repo.create(
          ownerKey: 'u',
          clientRecordId: 'local-1',
          metricType: 'heart_rate',
          valueNum: 72,
          unit: 'bpm',
          measuredAtUtc: at,
          sourceKey: 'manual',
        );
        await repo.create(
          ownerKey: 'u',
          clientRecordId: 'server-100',
          metricType: 'heart_rate',
          valueNum: 72,
          unit: 'bpm',
          measuredAtUtc: at,
          sourceKey: 'manual',
        );
        await db.update(
          LocalDatabase.tableRecords,
          <String, Object?>{'server_record_id': 100, 'sync_state': 'synced'},
          where: 'client_record_id = ?',
          whereArgs: <Object?>['server-100'],
        );

        expect(await repo.count(ownerKey: 'u'), 2);

        await LocalDatabase.onUpgrade(db, 4, 5);

        final RecordsPage after = await repo.list(ownerKey: 'u');
        expect(after.items, hasLength(1));
        expect(after.items.single.serverRecordId, 100);
        expect(after.items.single.syncState, SyncState.synced);
      },
    );

    test('never deletes rows that differ in any content field', () async {
      await repo.create(
        ownerKey: 'u',
        clientRecordId: 'a',
        metricType: 'heart_rate',
        valueNum: 72,
        unit: 'bpm',
        measuredAtUtc: at,
        sourceKey: 'manual',
      );
      await repo.create(
        ownerKey: 'u',
        clientRecordId: 'b',
        metricType: 'heart_rate',
        valueNum: 80,
        unit: 'bpm',
        measuredAtUtc: at,
        sourceKey: 'manual',
      );

      expect(await repo.count(ownerKey: 'u'), 2);

      await LocalDatabase.onUpgrade(db, 4, 5);

      final RecordsPage after = await repo.list(ownerKey: 'u');
      expect(after.items, hasLength(2));
    });

    test('no-op when there are no duplicates', () async {
      await repo.create(
        ownerKey: 'u',
        clientRecordId: 'a',
        metricType: 'heart_rate',
        valueNum: 72,
        unit: 'bpm',
        measuredAtUtc: at,
        sourceKey: 'manual',
      );

      await LocalDatabase.onUpgrade(db, 4, 5);

      final RecordsPage after = await repo.list(ownerKey: 'u');
      expect(after.items, hasLength(1));
    });
  });

  group('records validators (technical only, no medical judgement)', () {
    test('accepts Latin, Persian and Arabic-Indic digits', () {
      expect(RecordsValidators.number('72', required: true).value, 72);
      expect(RecordsValidators.number('۷۲.۵', required: true).value, 72.5);
      expect(RecordsValidators.number('٨٠', required: true).value, 80);
    });

    test('empty value: required only when the contract demands one', () {
      expect(RecordsValidators.number('', required: true).error, 'required');
      expect(RecordsValidators.number(null, required: false).error, isNull);
      expect(RecordsValidators.number(null, required: false).value, isNull);
    });

    test('rejects non-numeric, NaN and infinite input', () {
      expect(
        RecordsValidators.number('abc', required: true).error,
        'invalidNumber',
      );
      expect(
        RecordsValidators.number('NaN', required: true).error,
        'invalidNumber',
      );
      expect(
        RecordsValidators.number('Infinity', required: true).error,
        'invalidNumber',
      );
    });

    test('unusual but well-formed values pass: no clinical check', () {
      expect(RecordsValidators.number('9999', required: true).value, 9999);
      expect(RecordsValidators.number('-40', required: true).value, -40);
      expect(RecordsValidators.metricType('weight'), isNull);
    });

    test('length limits mirror the frozen contract', () {
      expect(RecordsValidators.unit('x' * 33), 'tooLong');
      expect(RecordsValidators.unit('kg'), isNull);
      expect(RecordsValidators.unit('  '), isNull);
      expect(RecordsValidators.note('n' * 1001), 'tooLong');
      expect(RecordsValidators.metricType(''), 'required');
      expect(RecordsValidators.metricType('x' * 65), 'tooLong');
    });

    test('at least one value slot; text is trimmed, blank is absent', () {
      expect(
        RecordsValidators.requireOneValue(a: null, b: null, text: null),
        'needsValue',
      );
      expect(
        RecordsValidators.requireOneValue(a: null, b: null, text: 'note'),
        isNull,
      );
      expect(RecordsValidators.cleanText('  hi  '), 'hi');
      expect(RecordsValidators.cleanText('   '), isNull);
    });

    test('date range rejects start after end', () {
      expect(
        RecordsValidators.dateRange(
          start: DateTime.utc(2026, 2, 2),
          end: DateTime.utc(2026, 2, 1),
        ),
        'badRange',
      );
      expect(
        RecordsValidators.dateRange(
          start: DateTime.utc(2026, 2, 1),
          end: DateTime.utc(2026, 2, 2),
        ),
        isNull,
      );
    });
  });
}
