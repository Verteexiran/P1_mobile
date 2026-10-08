import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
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

      expect(find.text(l.metricHeartRate), findsOneWidget);
      expect(find.text(l.metricWeight), findsNothing);
      expect(find.text(l.statusPending), findsOneWidget);
    });
  });
}
