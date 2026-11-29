/// Latest local value per visible metric for the Metrics tab.
///
/// Offline-first and network-free: the newest row per metric is read from
/// the local database, exactly like the Home dashboard's latest values.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/constants/visible_metrics.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';

/// UI state for the Metrics overview screen.
class MetricsState {
  const MetricsState({
    this.loading = true,
    this.error,
    this.values = const <String, HealthRecordLocal>{},
  });

  final bool loading;

  final Object? error;

  /// Newest local record per visible metric key (`measured_at` DESC, first
  /// hit wins because the page is newest-first).
  final Map<String, HealthRecordLocal> values;
}

/// Loads the newest local record for every metric in [kVisibleMetrics].
class MetricsController extends Notifier<MetricsState> {
  @override
  MetricsState build() {
    Future.microtask(refresh);
    return const MetricsState();
  }

  /// Refreshes latest values from the local database. Failures degrade to an
  /// error screen; the repository read never touches the network.
  Future<void> refresh() async {
    state = const MetricsState(loading: true);
    try {
      final HealthRecordRepository? repo = await _recordsRepository();
      if (repo == null) return;
      final String owner = await _ownerKey();
      // Newest 100 rows cover every visible metric; first hit per metric
      // wins because the list is measured_at DESC.
      final RecordsPage page = await repo.list(ownerKey: owner, limit: 100);
      final Map<String, HealthRecordLocal> newest =
          <String, HealthRecordLocal>{};
      for (final HealthRecordLocal row in page.items) {
        if (!newest.containsKey(row.metricType) &&
            kVisibleMetrics.contains(row.metricType)) {
          newest[row.metricType] = row;
        }
      }
      state = MetricsState(loading: false, values: newest);
    } catch (error) {
      state = MetricsState(loading: false, error: error);
    }
  }

  Future<HealthRecordRepository?> _recordsRepository() async {
    try {
      return await ref.read(healthRecordRepositoryProvider);
    } catch (_) {
      return null;
    }
  }

  Future<String> _ownerKey() async {
    try {
      final RecordsOwnerStore store = ref.read(recordsOwnerStoreProvider);
      final String? stored = await store.readOwner();
      if (stored != null && stored.isNotEmpty) return stored;
    } catch (_) {
      // Fall through to the local fallback.
    }
    return 'local';
  }
}

/// Latest local value per visible metric, plus loading and error state.
final NotifierProvider<MetricsController, MetricsState>
    metricsControllerProvider =
        NotifierProvider<MetricsController, MetricsState>(
  MetricsController.new,
);