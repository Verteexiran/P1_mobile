/// HOTFIX regression: saving a manual record invalidates the dashboard
/// (latest-values) cache so Home shows the new value without an app restart.
///
/// Uses an in-memory ffi database for local records and a scripted
/// [FakeAdapter] that 404s readiness/summary (dashboard degrades to
/// `noRecords`, latest values still load locally).
library;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:test_p1/core/features/analytics/analytics_providers.dart';
import 'package:test_p1/core/features/analytics/analytics_repository.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/providers.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';
import 'package:test_p1/features/records/manual_entry_controller.dart';
import 'package:test_p1/features/records/records_list_controller.dart';

import 'fake_adapter.dart';
import 'records_test_support.dart';

ApiClient _offlineClient(FakeAdapter adapter) {
  final Dio dio = Dio(BaseOptions(baseUrl: 'http://127.0.0.1:8000/api/v1'));
  dio.httpClientAdapter = adapter;
  return ApiClient(
    tokenStore: InMemoryTokenStore(),
    dio: dio,
    baseUrl: 'http://127.0.0.1:8000/api/v1',
  );
}

Map<String, Object?> _envelope(String code) => <String, Object?>{
      'error': <String, Object?>{
        'code': 'not_found',
        'message': 'English message never shown ($code).',
        'request_id': 'req-hotfix',
        'details': const <Map<String, String>>[],
      },
    };

void main() {
  late Database db;
  late InMemoryRecordsOwnerStore ownerStore;
  late FakeAdapter adapter;

  setUp(() async {
    db = await openRecordsTestDb();
    ownerStore = InMemoryRecordsOwnerStore();
    await ownerStore.setOwner('tester');
    adapter = FakeAdapter()
      ..setFallback(
        (RequestOptions _) =>
            FakeReply(statusCode: 404, json: _envelope('fallback')),
      );
  });

  tearDown(() async {
    await db.close();
  });

  ProviderContainer makeContainer() {
    return ProviderContainer(
      overrides: <Override>[
        healthRecordRepositoryProvider.overrideWith(
          (Ref ref) async => HealthRecordRepository(db),
        ),
        recordsOwnerStoreProvider.overrideWithValue(ownerStore),
        apiClientProvider.overrideWithValue(_offlineClient(adapter)),
        analyticsRepositoryProvider.overrideWith(
          (Ref ref) => AnalyticsRepository(client: ref.watch(apiClientProvider)),
        ),
      ],
    );
  }

  /// Waits until [check] passes or [timeout] elapses (dashboard loads async
  /// via Future.microtask + local reads).
  Future<void> waitFor(
    bool Function() check, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final DateTime deadline = DateTime.now().add(timeout);
    while (!check()) {
      if (DateTime.now().isAfter(deadline)) {
        fail('Timed out waiting for condition');
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test(
    'saving a manual record refreshes dashboard latest values without restart',
    () async {
      final ProviderContainer container = makeContainer();
      addTearDown(container.dispose);

      // Warm the dashboard once (empty latest values), like Home on launch.
      container.read(dashboardControllerProvider);
      await waitFor(
        () => !container.read(dashboardControllerProvider).loading,
      );
      expect(
        container.read(dashboardControllerProvider).latestValues,
        isEmpty,
      );

      // Save a new heart-rate record from the Add Record flow.
      final bool ok = await container
          .read(manualEntryControllerProvider.notifier)
          .save(
            valueRaw: '72',
            secondaryRaw: '',
            unitRaw: 'bpm',
            noteRaw: '',
            measuredAt: DateTime.now(),
          );
      expect(ok, isTrue);

      // Same container (no restart): dashboard must rebuild and show it.
      await waitFor(
        () => container
            .read(dashboardControllerProvider)
            .latestValues
            .any((row) => row.metricType == 'heart_rate'),
      );
      final DashboardState state = container.read(dashboardControllerProvider);
      expect(
        state.latestValues.map((row) => row.metricType),
        contains('heart_rate'),
      );

      // The records list cache is invalidated too.
      await waitFor(
        () => container
            .read(recordsListControllerProvider)
            .items
            .any((row) => row.metricType == 'heart_rate'),
      );
    },
  );
}
