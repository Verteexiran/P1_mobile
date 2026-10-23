/// M1 unit tests: watch brand rules, capability matrix, metric mapping,
/// aggregation, and the import service over an in-memory database.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:test_p1/core/features/health/fake_health_bridge.dart';
import 'package:test_p1/core/features/health/health_aggregation.dart';
import 'package:test_p1/core/features/health/health_bridge.dart';
import 'package:test_p1/core/features/health/health_import_helpers.dart';
import 'package:test_p1/core/features/health/health_import_service.dart';
import 'package:test_p1/core/features/health/health_import_service_impl.dart';
import 'package:test_p1/core/features/health/health_metric_mapping.dart';
import 'package:test_p1/core/features/health/health_platform.dart';
import 'package:test_p1/core/features/health/health_sample.dart';
import 'package:test_p1/core/features/health/watch_brand_rules.dart';
import 'package:test_p1/core/features/health/watch_capabilities.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';

import 'records_test_support.dart';

RawHealthSample sample({
  required String id,
  required String type,
  double value = 1,
  String unit = '',
  DateTime? start,
  DateTime? end,
  String originId = 'com.example.app',
  String originLabel = 'Example',
  String? manufacturer,
  String? model,
}) {
  final DateTime startUtc = start ?? DateTime.utc(2026, 10, 1, 10);
  return RawHealthSample(
    platformRecordId: id,
    platformType: type,
    value: value,
    unit: unit,
    startTimeUtc: startUtc,
    endTimeUtc: end ?? startUtc.add(const Duration(minutes: 1)),
    originAppId: originId,
    originLabel: originLabel,
    deviceKind: DeviceKindName.unknown,
    deviceManufacturer: manufacturer,
    deviceModel: model,
  );
}

/// A bridge that returns [raw] verbatim (no metric filtering), to exercise
/// the import service's own defensive skip of unmapped platform types.
class VerbatimFakeBridge extends FakeHealthBridge {
  VerbatimFakeBridge({required super.platform, required this.raw});

  final List<RawHealthSample> raw;

  @override
  Future<List<RawHealthSample>> readSince(
    List<String> metrics,
    DateTime fromUtc,
    DateTime toUtc,
  ) async {
    readCallCount++;
    return raw;
  }
}

void main() {
  group('watch brand rules', () {
    test('Samsung Health package on Android resolves to samsung', () {
      expect(
        resolveWatchBrand(
          platform: HealthPlatform.android,
          originId: 'com.sec.android.app.shealth',
          originLabel: 'Samsung Health',
        ),
        WatchBrand.samsung,
      );
    });

    test('origin label match is case-insensitive', () {
      expect(
        resolveWatchBrand(
          platform: HealthPlatform.android,
          originId: 'com.other',
          originLabel: 'SAMSUNG HEALTH',
        ),
        WatchBrand.samsung,
      );
    });

    test('Mi Fitness package on Android resolves to xiaomi', () {
      expect(
        resolveWatchBrand(
          platform: HealthPlatform.android,
          originId: 'com.xiaomi.wearable',
          originLabel: 'Mi Fitness',
        ),
        WatchBrand.xiaomi,
      );
    });

    test('manufacturer device rule resolves samsung on Android', () {
      expect(
        resolveWatchBrand(
          platform: HealthPlatform.android,
          originId: 'com.example',
          originLabel: 'Example',
          deviceManufacturer: 'Samsung',
          deviceModel: 'SM-R900',
        ),
        WatchBrand.samsung,
      );
    });

    test('Apple Watch hardware on iOS resolves to apple', () {
      expect(
        resolveWatchBrand(
          platform: HealthPlatform.ios,
          originId: 'com.apple.health',
          originLabel: 'Health',
          deviceManufacturer: 'Apple',
          deviceModel: 'Watch Series 9',
        ),
        WatchBrand.apple,
      );
    });

    test('unmatched sample resolves to unknown, never guessed', () {
      expect(
        resolveWatchBrand(
          platform: HealthPlatform.android,
          originId: 'com.example.fit',
          originLabel: 'Example Fit',
        ),
        WatchBrand.unknown,
      );
    });
  });

  group('watch capability matrix', () {
    test('contains exactly the six brand x platform cells', () {
      expect(kWatchCapabilityMatrix, hasLength(6));
    });

    test('samsung x android is supported', () {
      final WatchCapabilityEntry entry = watchCapabilityEntry(
        WatchBrand.samsung,
        HealthPlatform.android,
      );
      expect(entry.status, BrandMatrixStatus.supported);
      expect(entry.capability, WatchCapability.supported);
      expect(entry.dataPath, 'samsung_health_to_health_connect');
    });

    test('samsung x ios is not possible', () {
      expect(
        watchCapabilityEntry(WatchBrand.samsung, HealthPlatform.ios).status,
        BrandMatrixStatus.notPossibleOnPlatform,
      );
    });

    test('apple x android is not possible', () {
      expect(
        watchCapabilityEntry(WatchBrand.apple, HealthPlatform.android).status,
        BrandMatrixStatus.notPossibleOnPlatform,
      );
    });

    test('apple x ios is supported', () {
      expect(
        watchCapabilityEntry(WatchBrand.apple, HealthPlatform.ios).status,
        BrandMatrixStatus.supported,
      );
    });

    test('xiaomi x android depends on the watch app', () {
      expect(
        watchCapabilityEntry(WatchBrand.xiaomi, HealthPlatform.android).status,
        BrandMatrixStatus.dependsOnWatchApp,
      );
    });

    test('xiaomi x ios is unverified until a device proves it', () {
      expect(
        watchCapabilityEntry(WatchBrand.xiaomi, HealthPlatform.ios).status,
        BrandMatrixStatus.unverified,
      );
    });

    test('unknown brand has no matrix row and reads as unverified', () {
      final WatchCapabilityEntry entry = watchCapabilityEntry(
        WatchBrand.unknown,
        HealthPlatform.android,
      );
      expect(entry.status, BrandMatrixStatus.unverified);
      expect(entry.dataPath, isEmpty);
    });
  });

  group('metric mapping', () {
    test('every M1 platform type has a contract mapping', () {
      for (final String type in <String>[
        'HEART_RATE',
        'STEPS',
        'SLEEP_SESSION',
        'BLOOD_OXYGEN',
        'WEIGHT',
        'BODY_TEMPERATURE',
        'BLOOD_PRESSURE_SYSTOLIC',
        'BLOOD_PRESSURE_DIASTOLIC',
        'BLOOD_GLUCOSE',
      ]) {
        expect(metricMappingFor(type), isNotNull, reason: type);
      }
    });

    test('heart rate maps to heart_rate in bpm', () {
      final MetricMapping mapping = metricMappingFor('HEART_RATE')!;
      expect(mapping.metricKey, 'heart_rate');
      expect(mapping.contractUnit, 'bpm');
    });

    test('unsupported platform types have no mapping', () {
      expect(metricMappingFor('WORKOUT'), isNull);
      expect(metricMappingFor('HEART_RATE_VARIABILITY_SDNN'), isNull);
      expect(metricMappingFor('ACTIVE_ENERGY_BURNED'), isNull);
      expect(kUnsupportedPlatformTypes, contains('WORKOUT'));
    });

    test('weight converts lb and g to kg', () {
      final MetricMapping weight = metricMappingFor('WEIGHT')!;
      expect(
        convertToContractUnit(100, 'lb', weight)!,
        closeTo(45.359237, 0.0001),
      );
      expect(convertToContractUnit(70000, 'g', weight)!, closeTo(70.0, 0.001));
    });

    test('glucose converts mmol/L to mg/dL', () {
      final MetricMapping glucose = metricMappingFor('BLOOD_GLUCOSE')!;
      expect(
        convertToContractUnit(5.5, 'mmol/L', glucose)!,
        closeTo(99.085745, 0.001),
      );
    });

    test('temperature converts F to C', () {
      final MetricMapping temperature = metricMappingFor('BODY_TEMPERATURE')!;
      expect(
        convertToContractUnit(98.6, 'F', temperature)!,
        closeTo(37.0, 0.001),
      );
    });

    test('sleep converts hours, seconds and milliseconds to minutes', () {
      final MetricMapping sleep = metricMappingFor('SLEEP_SESSION')!;
      expect(convertToContractUnit(8, 'h', sleep), 480);
      expect(convertToContractUnit(120, 's', sleep), 2);
      expect(convertToContractUnit(60000, 'ms', sleep), 1);
    });

    test('unknown conversion returns null, never a wrong unit', () {
      final MetricMapping heartRate = metricMappingFor('HEART_RATE')!;
      expect(convertToContractUnit(70, 'km/h', heartRate), isNull);
      final MetricMapping weight = metricMappingFor('WEIGHT')!;
      expect(convertToContractUnit(70, 'stone', weight), isNull);
    });

    test('same or empty unit passes the value through', () {
      final MetricMapping heartRate = metricMappingFor('HEART_RATE')!;
      expect(convertToContractUnit(72, 'bpm', heartRate), 72);
      expect(convertToContractUnit(72, '', heartRate), 72);
    });
  });

  group('aggregation', () {
    test('empty input produces no rows, ever', () {
      expect(aggregateSamples(<RawHealthSample>[]), isEmpty);
    });

    test('heart rate samples in one hour become one hourly average', () {
      final List<AggregatedRecord> rows = aggregateSamples(<RawHealthSample>[
        sample(
          id: 'a',
          type: 'HEART_RATE',
          value: 60,
          start: DateTime.utc(2026, 10, 1, 10),
        ),
        sample(
          id: 'b',
          type: 'HEART_RATE',
          value: 80,
          start: DateTime.utc(2026, 10, 1, 10, 30),
        ),
      ]);
      expect(rows, hasLength(1));
      expect(rows.single.metricKey, 'heart_rate');
      expect(rows.single.valueNum, 70);
      expect(rows.single.sampleCount, 2);
      expect(rows.single.unit, 'bpm');
      expect(rows.single.measuredAtUtc, DateTime.utc(2026, 10, 1, 10));
    });

    test('steps across two days become two daily totals', () {
      final List<AggregatedRecord> rows = aggregateSamples(<RawHealthSample>[
        sample(
          id: 'a',
          type: 'STEPS',
          value: 1000,
          start: DateTime.utc(2026, 10, 1, 9),
        ),
        sample(
          id: 'b',
          type: 'STEPS',
          value: 2000,
          start: DateTime.utc(2026, 10, 1, 18),
        ),
        sample(
          id: 'c',
          type: 'STEPS',
          value: 500,
          start: DateTime.utc(2026, 10, 2, 9),
        ),
      ]);
      expect(rows, hasLength(2));
      final AggregatedRecord oct1 = rows.firstWhere(
        (AggregatedRecord r) => r.measuredAtUtc == DateTime.utc(2026, 10, 1),
      );
      expect(oct1.valueNum, 3000);
      expect(oct1.sampleCount, 2);
    });

    test('sleep session becomes minutes via the converter', () {
      final List<AggregatedRecord> rows = aggregateSamples(<RawHealthSample>[
        sample(
          id: 'sleep-1',
          type: 'SLEEP_SESSION',
          start: DateTime.utc(2026, 10, 1, 22),
          end: DateTime.utc(2026, 10, 2, 6),
        ),
      ], convert: convertSample);
      expect(rows, hasLength(1));
      expect(rows.single.metricKey, 'sleep');
      expect(rows.single.valueNum, 480);
      expect(rows.single.unit, 'min');
      expect(rows.single.sampleCount, 1);
    });

    test('systolic and diastolic in one hour pair into one row', () {
      final List<AggregatedRecord> rows = aggregateSamples(<RawHealthSample>[
        sample(
          id: 'sys',
          type: 'BLOOD_PRESSURE_SYSTOLIC',
          value: 120,
          unit: 'mmHg',
          start: DateTime.utc(2026, 10, 1, 8),
        ),
        sample(
          id: 'dia',
          type: 'BLOOD_PRESSURE_DIASTOLIC',
          value: 80,
          unit: 'mmHg',
          start: DateTime.utc(2026, 10, 1, 8, 5),
        ),
      ], convert: convertSample);
      expect(rows, hasLength(1));
      expect(rows.single.metricKey, 'blood_pressure');
      expect(rows.single.valueNum, 120);
      expect(rows.single.valueNumSecondary, 80);
    });

    test('a lone systolic half stays primary with a null secondary', () {
      final List<AggregatedRecord> rows = aggregateSamples(<RawHealthSample>[
        sample(
          id: 'sys',
          type: 'BLOOD_PRESSURE_SYSTOLIC',
          value: 120,
          unit: 'mmHg',
        ),
      ], convert: convertSample);
      expect(rows, hasLength(1));
      expect(rows.single.valueNum, 120);
      expect(rows.single.valueNumSecondary, isNull);
    });

    test('unmapped platform types are ignored entirely', () {
      final List<AggregatedRecord> rows = aggregateSamples(<RawHealthSample>[
        sample(id: 'w', type: 'WORKOUT', value: 30),
      ]);
      expect(rows, isEmpty);
    });
  });

  group('import service', () {
    // Every test uses its own owner key: the ffi in-memory database is a
    // process-wide singleton, so owner scoping keeps tests independent.
    List<RawHealthSample> heartSamples() => <RawHealthSample>[
      sample(
        id: 'hr-1',
        type: 'HEART_RATE',
        value: 60,
        start: DateTime.utc(2026, 10, 1, 10),
        end: DateTime.utc(2026, 10, 1, 10, 1),
      ),
      sample(
        id: 'hr-2',
        type: 'HEART_RATE',
        value: 80,
        start: DateTime.utc(2026, 10, 1, 10, 30),
        end: DateTime.utc(2026, 10, 1, 10, 31),
      ),
    ];

    test('first run uses the 30-day window, inserts one row, advances '
        'watermark', () async {
      const String owner = 'owner-first-run';
      final Database db = await openRecordsTestDb();
      final HealthRecordRepository repo = HealthRecordRepository(db);
      final HealthImportStore store = HealthImportStore(db);
      final HealthImportService service = HealthImportService(
        bridge: FakeHealthBridge(
          platform: HealthPlatform.android,
          samples: heartSamples(),
        ),
        records: repo,
        store: store,
      );
      final DateTime now = DateTime.utc(2026, 10, 1, 12);
      final HealthImportStatus status = await service.importNow(
        ownerKey: owner,
        nowUtc: now,
      );

      expect(status.ok, isTrue);
      expect(
        status.windowStartUtc,
        now.subtract(const Duration(days: kHealthImportDefaultWindowDays)),
      );
      expect(status.insertedCount, 1);
      expect(status.skippedUnsupported, 0);
      expect(status.perBrand[WatchBrand.unknown], 2);
      expect(await repo.count(ownerKey: owner), 1);

      final String clientId =
          'hc-android-heart_rate-'
          '${DateTime.utc(2026, 10, 1, 10).millisecondsSinceEpoch}-'
          '${DateTime.utc(2026, 10, 1, 10, 31).millisecondsSinceEpoch}';
      expect(
        await repo.existsClientRecordId(
          ownerKey: owner,
          clientRecordId: clientId,
        ),
        isTrue,
      );
      expect(await store.readWatermark(owner, HealthPlatform.android), now);
    });

    test(
      're-import with a rewound watermark inserts nothing (idempotent)',
      () async {
        const String owner = 'owner-reimport';
        final Database db = await openRecordsTestDb();
        final HealthRecordRepository repo = HealthRecordRepository(db);
        final HealthImportStore store = HealthImportStore(db);
        final HealthImportService service = HealthImportService(
          bridge: FakeHealthBridge(
            platform: HealthPlatform.android,
            samples: heartSamples(),
          ),
          records: repo,
          store: store,
        );
        final DateTime now = DateTime.utc(2026, 10, 1, 12);
        final HealthImportStatus first = await service.importNow(
          ownerKey: owner,
          nowUtc: now,
        );
        expect(first.insertedCount, 1);

        // Rewind the watermark so the same samples are read again; the stable
        // client id must make the second run a no-op.
        await store.writeWatermark(
          owner,
          HealthPlatform.android,
          DateTime.utc(2026, 10, 1, 9),
        );
        final HealthImportStatus second = await service.importNow(
          ownerKey: owner,
          nowUtc: now,
        );
        expect(second.ok, isTrue);
        expect(second.insertedCount, 0);
        expect(await repo.count(ownerKey: owner), 1);
      },
    );

    test('matrix blocks samsung rows on iOS without inserting', () async {
      const String owner = 'owner-ios-gate';
      final Database db = await openRecordsTestDb();
      final HealthRecordRepository repo = HealthRecordRepository(db);
      final HealthImportService service = HealthImportService(
        bridge: FakeHealthBridge(
          platform: HealthPlatform.ios,
          samples: <RawHealthSample>[
            sample(
              id: 'sh-1',
              type: 'HEART_RATE',
              value: 70,
              originId: 'com.sec.android.app.shealth',
              originLabel: 'Samsung Health',
            ),
          ],
        ),
        records: repo,
        store: HealthImportStore(db),
      );
      final HealthImportStatus status = await service.importNow(
        ownerKey: owner,
        nowUtc: DateTime.utc(2026, 10, 1, 12),
      );
      expect(status.ok, isTrue);
      expect(status.insertedCount, 0);
      expect(await repo.count(ownerKey: owner), 0);
    });

    test('a failing bridge surfaces as read_failed, never thrown', () async {
      const String owner = 'owner-read-failed';
      final Database db = await openRecordsTestDb();
      final HealthImportService service = HealthImportService(
        bridge: FakeHealthBridge(
          platform: HealthPlatform.android,
          shouldFailReads: true,
        ),
        records: HealthRecordRepository(db),
        store: HealthImportStore(db),
      );
      final HealthImportStatus status = await service.importNow(
        ownerKey: owner,
        nowUtc: DateTime.utc(2026, 10, 1, 12),
      );
      expect(status.ok, isFalse);
      expect(status.errorCode, 'read_failed');
      expect(status.insertedCount, 0);
    });

    test(
      'missing permission short-circuits without any platform read',
      () async {
        const String owner = 'owner-needs-permission';
        final Database db = await openRecordsTestDb();
        final FakeHealthBridge bridge = FakeHealthBridge(
          platform: HealthPlatform.android,
          availabilityValue: HealthAvailability.needsPermission,
        );
        final HealthImportService service = HealthImportService(
          bridge: bridge,
          records: HealthRecordRepository(db),
          store: HealthImportStore(db),
        );
        final HealthImportStatus status = await service.importNow(
          ownerKey: owner,
          nowUtc: DateTime.utc(2026, 10, 1, 12),
        );
        expect(status.ok, isFalse);
        expect(status.errorCode, 'needsPermission');
        expect(bridge.readCallCount, 0);
      },
    );

    test('unmapped samples are skipped and counted', () async {
      const String owner = 'owner-unmapped';
      final Database db = await openRecordsTestDb();
      final HealthImportService service = HealthImportService(
        bridge: VerbatimFakeBridge(
          platform: HealthPlatform.android,
          raw: <RawHealthSample>[
            sample(id: 'hr', type: 'HEART_RATE', value: 70),
            sample(id: 'wk', type: 'WORKOUT', value: 30),
          ],
        ),
        records: HealthRecordRepository(db),
        store: HealthImportStore(db),
      );
      final HealthImportStatus status = await service.importNow(
        ownerKey: owner,
        nowUtc: DateTime.utc(2026, 10, 1, 12),
      );
      expect(status.ok, isTrue);
      expect(status.skippedUnsupported, 1);
      expect(status.insertedCount, 1);
    });
  });

  group('brand gate and fake bridge', () {
    test('blocked brands report unavailable without any platform call', () {
      final FakeHealthBridge bridge = FakeHealthBridge(
        platform: HealthPlatform.android,
      );
      expect(bridge.brandStatus(WatchBrand.apple).blocked, isTrue);
      expect(bridge.brandStatus(WatchBrand.samsung).blocked, isFalse);
      expect(bridge.readCallCount, 0);
    });

    test('readSince filters by window and metric', () async {
      final FakeHealthBridge bridge = FakeHealthBridge(
        platform: HealthPlatform.android,
        samples: <RawHealthSample>[
          sample(id: 'in', type: 'HEART_RATE', value: 70),
          sample(
            id: 'out',
            type: 'HEART_RATE',
            value: 70,
            start: DateTime.utc(2020, 1, 1),
          ),
          sample(id: 'other', type: 'STEPS', value: 10),
        ],
      );
      final List<RawHealthSample> got = await bridge.readSince(
        <String>['heart_rate'],
        DateTime.utc(2026, 9, 1),
        DateTime.utc(2026, 11, 1),
      );
      expect(got, hasLength(1));
      expect(got.single.platformRecordId, 'in');
    });
  });

  group('import helpers', () {
    test('single-sample rows keep the platform record id in the client id', () {
      final RawHealthSample probe = sample(id: 'rec-9', type: 'HEART_RATE');
      final AggregatedRecord row = AggregatedRecord(
        metricKey: 'heart_rate',
        valueNum: 70,
        unit: 'bpm',
        measuredAtUtc: probe.startTimeUtc,
        windowStartUtc: probe.startTimeUtc,
        windowEndUtc: probe.endTimeUtc,
        sampleCount: 1,
        platformType: 'HEART_RATE',
      );
      expect(
        stableClientId(HealthPlatform.android, row, probe),
        'hc-android-rec-9',
      );
    });

    test('summary rows fall back to the window-based client id', () {
      final RawHealthSample probe = sample(id: 'rec-9', type: 'HEART_RATE');
      final AggregatedRecord row = AggregatedRecord(
        metricKey: 'heart_rate',
        valueNum: 70,
        unit: 'bpm',
        measuredAtUtc: probe.startTimeUtc,
        windowStartUtc: probe.startTimeUtc,
        windowEndUtc: probe.endTimeUtc,
        sampleCount: 4,
        platformType: 'HEART_RATE',
      );
      final String clientId = stableClientId(HealthPlatform.ios, row, probe);
      expect(clientId, startsWith('hc-ios-heart_rate-'));
      expect(clientId, isNot(contains('rec-9')));
    });

    test('jsonStr escapes quotes, backslashes and newlines', () {
      expect(jsonStr('a"b\\c\nd'), '"a\\"b\\\\c\\nd"');
    });

    test('provenance keeps source, origin, brand and sample count', () {
      final RawHealthSample probe = sample(
        id: 'x',
        type: 'HEART_RATE',
        originLabel: 'Samsung Health',
        manufacturer: 'Samsung',
      );
      final AggregatedRecord row = AggregatedRecord(
        metricKey: 'heart_rate',
        valueNum: 70,
        unit: 'bpm',
        measuredAtUtc: probe.startTimeUtc,
        windowStartUtc: probe.startTimeUtc,
        windowEndUtc: probe.endTimeUtc,
        sampleCount: 2,
        platformType: 'HEART_RATE',
      );
      final String? extra = provenanceExtra(
        HealthPlatform.android,
        probe,
        WatchBrand.samsung,
        row,
      );
      expect(extra, isNotNull);
      expect(extra, contains('"source":"health_connect"'));
      expect(extra, contains('"brand":"samsung"'));
      expect(extra, contains('"samples":2'));
      expect(extra, contains('Samsung Health'));
    });

    test('convertSample turns a sleep session into minutes', () {
      final RawHealthSample session = sample(
        id: 's',
        type: 'SLEEP_SESSION',
        start: DateTime.utc(2026, 10, 1, 23),
        end: DateTime.utc(2026, 10, 2, 7),
      );
      expect(convertSample(session), 480);
    });

    test('convertSample rejects a zero-length sleep session', () {
      final RawHealthSample session = sample(
        id: 's',
        type: 'SLEEP_SESSION',
        start: DateTime.utc(2026, 10, 1, 23),
        end: DateTime.utc(2026, 10, 1, 23),
      );
      expect(convertSample(session), isNull);
    });
  });
}
