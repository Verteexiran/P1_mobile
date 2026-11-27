/// F07 dashboard state for the Home tab: the 7-day summary and the latest
/// local value per metric. Never throws — failures
/// become [DashboardState.offline] or [DashboardState.errorCode].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/analytics/analytics_dtos.dart';
import 'package:test_p1/core/features/analytics/analytics_providers.dart';
import 'package:test_p1/core/features/analytics/analytics_repository.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';

/// The metrics the Home "latest values" card and the Insights picker know.
/// They are exactly the metric types the app itself can record, so every
/// entry has a Farsi label in the localization file.
const List<String> kDashboardMetrics = <String>[
  'heart_rate',
  'blood_pressure',
  'glucose',
  'weight',
  'spo2',
  'temperature',
];

/// Immutable UI state of the Home dashboard.
class DashboardState {
  const DashboardState({
    this.loading = true,
    this.offline = false,
    this.errorCode,
    this.summary,
    this.latestValues = const <HealthRecordLocal>[],
    this.todayRecords = const <HealthRecordLocal>[],
    this.todayRecordsError = false,
  });

  final bool loading;

  /// The last refresh failed because the device could not be reached.
  /// Stale data stays on screen; the pill says "offline".
  final bool offline;

  /// Non-network failure code (resolved), for the friendly error box.
  final String? errorCode;

  final SummaryResponse? summary;

  /// Newest local record per known metric (offline-first, never null).
  final List<HealthRecordLocal> latestValues;

  /// Every health record measured during the current local calendar day.
  final List<HealthRecordLocal> todayRecords;

  /// A local database failure while loading today's records.
  final bool todayRecordsError;

  DashboardState copyWith({
    bool? loading,
    bool? offline,
    String? Function()? errorCode,
    SummaryResponse? Function()? summary,
    List<HealthRecordLocal>? latestValues,
    List<HealthRecordLocal>? todayRecords,
    bool? todayRecordsError,
  }) {
    return DashboardState(
      loading: loading ?? this.loading,
      offline: offline ?? this.offline,
      errorCode: errorCode != null ? errorCode() : this.errorCode,
      summary: summary != null ? summary() : this.summary,
      latestValues: latestValues ?? this.latestValues,
      todayRecords: todayRecords ?? this.todayRecords,
      todayRecordsError: todayRecordsError ?? this.todayRecordsError,
    );
  }
}

/// Loads the summary from the backend and the latest local values.
class DashboardController extends Notifier<DashboardState> {
  @override
  DashboardState build() {
    Future.microtask(refresh);
    return const DashboardState();
  }

  /// Refreshes every dashboard source. Partial failure is fine: each
  /// source degrades independently (stale data + offline pill).
  Future<void> refresh() async {
    state = state.copyWith(
      loading: true,
      offline: false,
      errorCode: () => null,
      todayRecordsError: false,
    );
    await Future.wait(<Future<void>>[
      _loadSummary(),
      _loadLatestValues(),
      _loadTodayRecords(),
    ]);
    state = state.copyWith(loading: false);
  }

  Future<void> _loadSummary() async {
    final DateTime now = DateTime.now().toUtc();
    final ApiResult<SummaryResponse> result = await _repo.summary(
      startUtc: now.subtract(const Duration(days: 7)),
      endUtc: now,
    );
    switch (result) {
      case ApiOk<SummaryResponse>(:final SummaryResponse data):
        state = state.copyWith(offline: false, summary: () => data);
      case ApiErr<SummaryResponse>(:final AppFailure failure):
        _applyFailure(failure);
    }
  }

  Future<void> _loadLatestValues() async {
    try {
      final HealthRecordRepository? repo = await _recordsRepository();
      if (repo == null) return;
      final String owner = await _ownerKey();
      // Newest 100 rows cover every metric the card shows; first hit per
      // metric wins because the list is measured_at DESC.
      final RecordsPage page = await repo.list(ownerKey: owner, limit: 100);
      final Map<String, HealthRecordLocal> newest =
          <String, HealthRecordLocal>{};
      for (final HealthRecordLocal row in page.items) {
        if (!newest.containsKey(row.metricType) &&
            kDashboardMetrics.contains(row.metricType)) {
          newest[row.metricType] = row;
        }
      }
      state = state.copyWith(
        latestValues: kDashboardMetrics
            .map((String key) => newest[key])
            .whereType<HealthRecordLocal>()
            .toList(),
      );
    } catch (_) {
      // Local reads never break the dashboard; the card shows its empty
      // state instead.
    }
  }

  Future<void> _loadTodayRecords() async {
    try {
      final HealthRecordRepository? repo = await _recordsRepository();
      if (repo == null) {
        state = state.copyWith(todayRecordsError: true);
        return;
      }
      final String owner = await _ownerKey();
      final DateTime now = DateTime.now();
      final DateTime startLocal = DateTime(now.year, now.month, now.day);
      final DateTime endLocal = DateTime(now.year, now.month, now.day + 1);
      final RecordsFilter filter = RecordsFilter(
        startUtc: startLocal.toUtc(),
        endUtc: endLocal.toUtc().subtract(const Duration(milliseconds: 1)),
      );
      final List<HealthRecordLocal> records = <HealthRecordLocal>[];
      int offset = 0;
      RecordsPage page;
      do {
        page = await repo.list(
          ownerKey: owner,
          filter: filter,
          limit: 500,
          offset: offset,
        );
        records.addAll(page.items);
        offset += page.items.length;
      } while (page.hasMore);
      state = state.copyWith(todayRecords: records, todayRecordsError: false);
    } catch (_) {
      state = state.copyWith(todayRecordsError: true);
    }
  }

  void _applyFailure(AppFailure failure) {
    if (_isOffline(failure)) {
      state = state.copyWith(offline: true);
      return;
    }
    state = state.copyWith(errorCode: () => failure.resolvedCode);
  }

  static bool _isOffline(AppFailure failure) {
    return switch (failure.resolvedCode) {
      AppErrorCode.network ||
      AppErrorCode.timeout ||
      AppErrorCode.offline => true,
      _ => false,
    };
  }

  AnalyticsRepository get _repo => ref.read(analyticsRepositoryProvider);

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

/// Dashboard state for the Home tab.
final NotifierProvider<DashboardController, DashboardState>
dashboardControllerProvider =
    NotifierProvider<DashboardController, DashboardState>(
      DashboardController.new,
    );
