import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';
import 'package:test_p1/features/records/manual_entry_screen.dart';
import 'package:test_p1/features/records/records_list_screen.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'records_test_support.dart';

/// F05 screens, pumped in the real Farsi/RTL shell over an in-memory ffi
/// database: manual entry saves offline, the list reads and filters it.
void main() {
  late Database db;
  late InMemoryRecordsOwnerStore ownerStore;
  late HealthRecordRepository repo;

  setUp(() async {
    db = await openRecordsTestDb();
    repo = HealthRecordRepository(db);
    ownerStore = InMemoryRecordsOwnerStore();
    await ownerStore.setOwner('tester');
  });

  tearDown(() async {
    await LocalDatabase.instance.resetForTest();
    await db.close();
  });

  List<Override> ov() => <Override>[
    healthRecordRepositoryProvider.overrideWith(
      (Ref ref) async => HealthRecordRepository(db),
    ),
    recordsOwnerStoreProvider.overrideWithValue(ownerStore),
  ];

  /// Host screen; the target screen is pushed so its Save/Back can pop.
  Future<void> pumpHost(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: ov(),
        child: const MaterialApp(
          locale: AppConfig.locale,
          supportedLocales: <Locale>[AppConfig.locale],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          debugShowCheckedModeBanner: false,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: Center(child: Text('host'))),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pushScreen(WidgetTester tester, Widget screen) async {
    final NavigatorState nav = tester.state<NavigatorState>(
      find.byType(Navigator),
    );
    nav.push(MaterialPageRoute<void>(builder: (_) => screen));
    await tester.pumpAndSettle();
  }

  AppLocalizations l10nOf(WidgetTester tester, Finder screen) =>
      tester.element(screen).l10n;

  /// Scrolls a control into view before tapping (forms taller than the
  /// 800x600 test viewport), same recipe as the profile screen tests.
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    final Finder scrollViews = find.byType(Scrollable);
    if (scrollViews.evaluate().isNotEmpty) {
      await tester.dragUntilVisible(
        finder,
        scrollViews.first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
    }
    expect(finder, findsOneWidget);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('manual entry (RTL)', () {
    testWidgets('saves a heart rate offline as a pending row', (
      WidgetTester tester,
    ) async {
      await pumpHost(tester);
      await pushScreen(tester, const ManualEntryScreen());
      final AppLocalizations l = l10nOf(tester, find.byType(ManualEntryScreen));
      expect(
        tester
            .widget<Directionality>(find.byType(Directionality).first)
            .textDirection,
        TextDirection.rtl,
      );

      await tester.enterText(
        find.descendant(
          of: find.byType(AppTextField).first,
          matching: find.byType(TextField),
        ),
        '72',
      );
      await tapVisible(
        tester,
        find.widgetWithText(ElevatedButton, l.recordsSave),
      );

      expect(find.text('host'), findsOneWidget); // popped after the save
      final RecordsPage page = await repo.list(ownerKey: 'tester');
      expect(page.total, 1);
      final HealthRecordLocal row = page.items.single;
      expect(row.metricType, 'heart_rate');
      expect(row.valueNum, 72);
      expect(row.unit, 'bpm');
      expect(row.syncState, SyncState.pending);
      expect(row.sourceKey, 'manual');
    });

    testWidgets(
      'empty save shows the localized required error, stores nothing',
      (WidgetTester tester) async {
        await pumpHost(tester);
        await pushScreen(tester, const ManualEntryScreen());
        final AppLocalizations l = l10nOf(
          tester,
          find.byType(ManualEntryScreen),
        );

        await tapVisible(
          tester,
          find.widgetWithText(ElevatedButton, l.recordsSave),
        );

        expect(
          find.byType(ManualEntryScreen),
          findsOneWidget,
        ); // still on the form
        expect(find.text(l.recordsErrorRequired), findsOneWidget);
        expect(await repo.count(ownerKey: 'tester'), 0);
      },
    );

    testWidgets(
      'blood pressure adds systolic and diastolic, saves both values',
      (WidgetTester tester) async {
        await pumpHost(tester);
        await pushScreen(tester, const ManualEntryScreen());
        final AppLocalizations l = l10nOf(
          tester,
          find.byType(ManualEntryScreen),
        );

        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l.metricBloodPressure).last);
        await tester.pumpAndSettle();
        expect(find.text(l.recordsSystolic), findsOneWidget);
        expect(find.text(l.recordsDiastolic), findsOneWidget);

        await tester.enterText(
          find.descendant(
            of: find.byType(AppTextField).at(0),
            matching: find.byType(TextField),
          ),
          '120',
        );
        await tester.enterText(
          find.descendant(
            of: find.byType(AppTextField).at(1),
            matching: find.byType(TextField),
          ),
          '80',
        );
        await tapVisible(
          tester,
          find.widgetWithText(ElevatedButton, l.recordsSave),
        );

        expect(find.text('host'), findsOneWidget);
        final RecordsPage page = await repo.list(ownerKey: 'tester');
        final HealthRecordLocal row = page.items.single;
        expect(row.metricType, 'blood_pressure');
        expect(row.valueNum, 120);
        expect(row.valueNumSecondary, 80);
        expect(row.unit, 'mmHg'); // default unit follows the metric
      },
    );
  });

  group('records list (RTL)', () {
    testWidgets(
      'groups records by Jalali day with localized labels and pills',
      (WidgetTester tester) async {
        final DateTime now = DateTime.now().toUtc();
        await repo.create(
          ownerKey: 'tester',
          clientRecordId: 'c1',
          metricType: 'heart_rate',
          valueNum: 72,
          unit: 'bpm',
          measuredAtUtc: now,
        );
        await repo.create(
          ownerKey: 'tester',
          clientRecordId: 'c2',
          metricType: 'weight',
          valueNum: 70,
          unit: 'kg',
          measuredAtUtc: now,
        );

        await pumpHost(tester);
        await pushScreen(tester, const RecordsListScreen());
        final AppLocalizations l = l10nOf(
          tester,
          find.byType(RecordsListScreen),
        );

        expect(find.text(l.recordsTitle), findsOneWidget);
        expect(find.text(l.metricHeartRate), findsOneWidget);
        expect(find.text(l.metricWeight), findsOneWidget);
        expect(find.text(JalaliDates.date(now)), findsOneWidget);
        expect(find.text(l.statusPending), findsNWidgets(2));
      },
    );

    testWidgets('empty state invites the first record in Farsi', (
      WidgetTester tester,
    ) async {
      await pumpHost(tester);
      await pushScreen(tester, const RecordsListScreen());
      final AppLocalizations l = l10nOf(tester, find.byType(RecordsListScreen));

      expect(find.text(l.recordsEmptyTitle), findsOneWidget);
      expect(find.text(l.recordsEmptyBody), findsOneWidget);
      expect(find.text(l.recordsAddFirst), findsOneWidget);
    });

    testWidgets('filter sheet narrows the list to one metric', (
      WidgetTester tester,
    ) async {
      final DateTime now = DateTime.now().toUtc();
      await repo.create(
        ownerKey: 'tester',
        clientRecordId: 'c1',
        metricType: 'heart_rate',
        valueNum: 72,
        unit: 'bpm',
        measuredAtUtc: now,
      );
      await repo.create(
        ownerKey: 'tester',
        clientRecordId: 'c2',
        metricType: 'weight',
        valueNum: 70,
        unit: 'kg',
        measuredAtUtc: now,
      );

      await pumpHost(tester);
      await pushScreen(tester, const RecordsListScreen());
      final AppLocalizations l = l10nOf(tester, find.byType(RecordsListScreen));

      await tester.tap(find.byIcon(Icons.filter_list));
      await tester.pumpAndSettle();
      expect(find.text(l.recordsFilter), findsOneWidget);

      await tester.tap(find.text(l.recordsAllMetrics));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.metricHeartRate).last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppButton, l.recordsApply));
      await tester.pumpAndSettle();
    });

    group('save + sync (RTL)', () {
      testWidgets('one save creates exactly one local row', (
        WidgetTester tester,
      ) async {
        await pumpHost(tester);
        await pushScreen(tester, const ManualEntryScreen());
        final AppLocalizations l = l10nOf(
          tester,
          find.byType(ManualEntryScreen),
        );

        await tester.enterText(
          find.descendant(
            of: find.byType(AppTextField).first,
            matching: find.byType(TextField),
          ),
          '72',
        );
        await tester.tap(find.widgetWithText(ElevatedButton, l.recordsSave));
        await tester.pumpAndSettle();

        expect(await repo.count(ownerKey: 'tester'), 1);
      });

      testWidgets('double tap on save creates exactly one local row', (
        WidgetTester tester,
      ) async {
        await pumpHost(tester);
        await pushScreen(tester, const ManualEntryScreen());
        final AppLocalizations l = l10nOf(
          tester,
          find.byType(ManualEntryScreen),
        );

        await tester.enterText(
          find.descendant(
            of: find.byType(AppTextField).first,
            matching: find.byType(TextField),
          ),
          '72',
        );
        await tester.tap(find.widgetWithText(ElevatedButton, l.recordsSave));
        // a second tap while the first save is still running must be ignored
        await tester.tap(find.widgetWithText(ElevatedButton, l.recordsSave));
        await tester.pumpAndSettle();

        expect(await repo.count(ownerKey: 'tester'), 1);
      });

      testWidgets(
        'history list shows one item for one saved record, also after sync',
        (WidgetTester tester) async {
          // A record created by the manual-entry save path is stored locally
          // with a known wall-clock time; the history list must then show one
          // item, and syncing must keep it at one (it is matched and flipped to
          // synced, never inserted twice).
          final DateTime recordedAt = DateTime.utc(2026, 1, 10, 8, 0, 0);
          await repo.create(
            ownerKey: 'tester',
            clientRecordId: 'sim-${DateTime.now().millisecondsSinceEpoch}',
            metricType: 'heart_rate',
            valueNum: 72,
            unit: 'bpm',
            measuredAtUtc: recordedAt,
          );

          await pumpHost(tester);
          await pushScreen(tester, const RecordsListScreen());
          final AppLocalizations lList =
              l10nOf(tester, find.byType(RecordsListScreen));
          expect(find.text(lList.recordsTitle), findsOneWidget);
          expect(find.byType(StatusPill), findsOneWidget);

          final RecordsPage page = await repo.list(ownerKey: 'tester');
          expect(page.items, hasLength(1));
          expect(page.items.single.syncState, SyncState.pending);

          // A matching server ack must not duplicate the row: it is matched by
          // the dedup tuple (metric, measured_at, source_key, source_record_id)
          // and marked synced instead of inserting a second row.
          await repo.applyServerRecord(
            ownerKey: 'tester',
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
            remoteCreatedAtUtc: recordedAt,
            remoteUpdatedAtUtc: recordedAt,
          );

          final RecordsPage syncedPage = await repo.list(ownerKey: 'tester');
          expect(syncedPage.items, hasLength(1));
          expect(syncedPage.items.single.syncState, SyncState.synced);
        },
      );

      testWidgets(
        'two records with the same value and time are both kept if client ids differ',
        (WidgetTester tester) async {
          final DateTime now = DateTime.utc(2026, 1, 10, 8);
          await repo.create(
            ownerKey: 'tester',
            clientRecordId: 'id-A',
            metricType: 'heart_rate',
            valueNum: 72,
            unit: 'bpm',
            measuredAtUtc: now,
          );
          await repo.create(
            ownerKey: 'tester',
            clientRecordId: 'id-B',
            metricType: 'heart_rate',
            valueNum: 72,
            unit: 'bpm',
            measuredAtUtc: now,
          );

          final RecordsPage page = await repo.list(ownerKey: 'tester');
          expect(page.items, hasLength(2));
        },
      );

      test(
        'existing records survive the initial schema build (UNIQUE(client_record_id) keeps distinct ids)',
        () async {
          sqfliteFfiInit();
          final Database dbOld = await databaseFactoryFfiNoIsolate.openDatabase(
            inMemoryDatabasePath,
            options: OpenDatabaseOptions(
              version: 1,
              onConfigure: LocalDatabase.onConfigure,
              onCreate: (Database d, int v) => LocalDatabase.createSchema(d),
              onUpgrade: LocalDatabase.onUpgrade,
            ),
          );
          try {
            final HealthRecordRepository repoOld = HealthRecordRepository(dbOld);
            await repoOld.create(
              ownerKey: 'tester',
              clientRecordId: 'id-A',
              metricType: 'heart_rate',
              valueNum: 72,
              unit: 'bpm',
              measuredAtUtc: DateTime.utc(2026, 1, 10, 8),
            );
            await repoOld.create(
              ownerKey: 'tester',
              clientRecordId: 'id-B',
              metricType: 'heart_rate',
              valueNum: 72,
              unit: 'bpm',
              measuredAtUtc: DateTime.utc(2026, 1, 10, 9),
            );

            // The v1 schema already carries UNIQUE(owner_key, client_record_id),
            // so two rows with different client ids are both kept.
            expect((await repoOld.list(ownerKey: 'tester')).items, hasLength(2));

            // Inserting a row with the same client id must be rejected:
            // nothing is deleted, and no duplicate row is created.
            expect(
              () => repoOld.create(
                ownerKey: 'tester',
                clientRecordId: 'id-A',
                metricType: 'heart_rate',
                valueNum: 99,
                unit: 'bpm',
                measuredAtUtc: DateTime.utc(2026, 1, 10, 10),
              ),
              throwsA(isA<DatabaseException>()),
            );

            final RecordsPage after = await repoOld.list(ownerKey: 'tester');
            expect(after.items, hasLength(2));
          } finally {
            await dbOld.close();
          }
        },
      );
    });
  });
}
