import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/features/insights/insight_trend_controller.dart';
import 'package:test_p1/features/metrics/metric_detail_screen.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'records_test_support.dart';

/// Trend controller fake: fixed state, and load() never touches the network.
class _FakeInsightController extends InsightTrendController {
  _FakeInsightController(this._initial);

  final InsightTrendState _initial;

  @override
  InsightTrendState build() => _initial;

  @override
  Future<void> load({
    required String metricType,
    required InsightRange range,
  }) async {}
}

void main() {
  late Database db;
  late InMemoryRecordsOwnerStore ownerStore;

  setUp(() async {
    db = await openRecordsTestDb();
    ownerStore = InMemoryRecordsOwnerStore();
    await ownerStore.setOwner('tester');
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> pumpDetail(WidgetTester tester, InsightTrendState trend) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthRecordRepositoryProvider.overrideWith(
            (Ref ref) async => HealthRecordRepository(db),
          ),
          recordsOwnerStoreProvider.overrideWithValue(ownerStore),
          insightTrendControllerProvider.overrideWith(
            () => _FakeInsightController(trend),
          ),
        ],
        child: const MaterialApp(
          locale: AppConfig.locale,
          supportedLocales: <Locale>[AppConfig.locale],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          debugShowCheckedModeBanner: false,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MetricDetailScreen(metricType: 'heart_rate'),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('loading shows a spinner while the trend loads', (
    WidgetTester tester,
  ) async {
    await pumpDetail(
      tester,
      const InsightTrendState(loading: true, metricType: 'heart_rate'),
    );
    expect(find.byType(CircularProgressIndicator), findsWidgets);
  });

  testWidgets('empty history shows the empty message', (
    WidgetTester tester,
  ) async {
    await pumpDetail(
      tester,
      const InsightTrendState(metricType: 'heart_rate'),
    );
    final AppLocalizations l = tester
        .element(find.byType(MetricDetailScreen))
        .l10n;
    expect(find.text(l.metricsHistoryEmpty), findsOneWidget);
  });

  testWidgets('two records render two rows with their values', (
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      final HealthRecordRepository repo = HealthRecordRepository(db);
      await repo.create(
        ownerKey: 'tester',
        clientRecordId: 'rec-a',
        metricType: 'heart_rate',
        valueNum: 72,
        unit: 'bpm',
        measuredAtUtc: DateTime.utc(2026, 10, 3, 10, 30),
      );
      await repo.create(
        ownerKey: 'tester',
        clientRecordId: 'rec-b',
        metricType: 'heart_rate',
        valueNum: 80,
        unit: 'bpm',
        measuredAtUtc: DateTime.utc(2026, 10, 4, 9),
      );
    });
    await pumpDetail(
      tester,
      const InsightTrendState(metricType: 'heart_rate'),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('۷۲'), findsOneWidget);
    expect(find.textContaining('۸۰'), findsOneWidget);
  });
}