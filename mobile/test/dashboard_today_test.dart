import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/features/analytics/analytics_dtos.dart';
import 'package:test_p1/core/features/analytics/analytics_providers.dart';
import 'package:test_p1/core/features/analytics/analytics_repository.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/home/home_screen.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'records_test_support.dart';

class _Analytics extends AnalyticsRepository {
  _Analytics() : super(client: ApiClient(tokenStore: InMemoryTokenStore()));

  @override
  Future<ApiResult<SummaryResponse>> summary({
    required DateTime startUtc,
    required DateTime endUtc,
  }) async {
    return const ApiOk<SummaryResponse>(
      data: SummaryResponse(
        recordCount: 0,
        metrics: <SummaryMetric>[],
        generatedAt: '',
      ),
    );
  }
}

void main() {
  test(
    'dashboard includes all records in the current local day only',
    () async {
      final db = await openRecordsTestDb();
      final InMemoryRecordsOwnerStore ownerStore = InMemoryRecordsOwnerStore();
      await ownerStore.setOwner('today-test-owner');
      final HealthRecordRepository repository = HealthRecordRepository(db);
      final DateTime now = DateTime.now();
      final DateTime start = DateTime(now.year, now.month, now.day);
      final DateTime nextDay = DateTime(now.year, now.month, now.day + 1);

      await repository.create(
        ownerKey: 'today-test-owner',
        clientRecordId: 'today-manual',
        metricType: 'weight',
        valueNum: 70,
        unit: 'kg',
        measuredAtUtc: start.add(const Duration(minutes: 5)).toUtc(),
      );
      await repository.create(
        ownerKey: 'today-test-owner',
        clientRecordId: 'today-imported',
        metricType: 'heart_rate',
        valueNum: 72,
        unit: 'bpm',
        sourceKey: 'google_fit',
        measuredAtUtc: now.toUtc(),
      );
      await repository.create(
        ownerKey: 'today-test-owner',
        clientRecordId: 'yesterday',
        metricType: 'weight',
        valueNum: 69,
        unit: 'kg',
        measuredAtUtc: start.subtract(const Duration(milliseconds: 1)).toUtc(),
      );
      await repository.create(
        ownerKey: 'today-test-owner',
        clientRecordId: 'tomorrow',
        metricType: 'weight',
        valueNum: 71,
        unit: 'kg',
        measuredAtUtc: nextDay.toUtc(),
      );

      final ProviderContainer container = ProviderContainer.test(
        overrides: [
          analyticsRepositoryProvider.overrideWithValue(_Analytics()),
          healthRecordRepositoryProvider.overrideWith(
            (Ref ref) async => repository,
          ),
          recordsOwnerStoreProvider.overrideWithValue(ownerStore),
        ],
      );
      final Completer<DashboardState> loaded = Completer<DashboardState>();
      final ProviderSubscription<DashboardState> subscription = container
          .listen(dashboardControllerProvider, (_, DashboardState state) {
            if (!state.loading && !loaded.isCompleted) loaded.complete(state);
          });
      try {
        final DashboardState state = await loaded.future.timeout(
          const Duration(seconds: 10),
        );
        expect(state.todayRecords, hasLength(2));
        expect(
          state.todayRecords.map((record) => record.clientRecordId),
          containsAll(<String>['today-manual', 'today-imported']),
        );
        expect(state.todayRecordsError, isFalse);
      } finally {
        subscription.close();
        container.dispose();
        await db.close();
      }
    },
  );

  testWidgets('greeting switches at the specified local-clock boundaries', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: AppConfig.locale,
        supportedLocales: <Locale>[AppConfig.locale],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: _GreetingCases(),
      ),
    );

    expect(find.text('شب بخیر'), findsNWidgets(2));
    expect(find.text('صبح بخیر'), findsNWidgets(2));
    expect(find.text('عصر بخیر'), findsNWidgets(2));
  });
}

class _GreetingCases extends StatelessWidget {
  const _GreetingCases();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    return Column(
      children: <Widget>[
        for (final int hour in <int>[4, 5, 11, 12, 17, 18])
          Text(homeGreeting(l, hour)),
      ],
    );
  }
}
