/// F07 dashboard state for the Home tab: the readiness snapshot, the 7-day
/// summary and the latest local value per metric. Never throws — failures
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
    this.noRecords = false,
    this.readiness,
    this.summary,
    this.latestValues = const <HealthRecordLocal>[],
  });

  final bool loading;

  /// The last refresh failed because the device could not be reached.
  /// Stale data stays on screen; the pill says "offline".
  final bool offline;

  /// Non-network failure code (resolved), for the friendly error box.
  final String? errorCode;

  /// Readiness answered 404: the account has no records at all.
  final bool noRecords;

  final ReadinessSnapshot? readiness;
  final SummaryResponse? summary;

  /// Newest local record per known metric (offline-first, never null).
  final List<HealthRecordLocal> latestValues;

  DashboardState copyWith({
    bool? loading,
    bool? offline,
    String? Function()? errorCode,
    bool? noRecords,
    ReadinessSnapshot? Function()? readiness,
    SummaryResponse? Function()? summary,
    List<HealthRecordLocal>? latestValues,
  }) {
    return DashboardState(
      loading: loading ?? this.loading,
      offline: offline ?? this.offline,
      errorCode: errorCode != null ? errorCode() : this.errorCode,
      noRecords: noRecords ?? this.noRecords,
      readiness: readiness != null ? readiness() : this.readiness,
      summary: summary != null ? summary() : this.summary,
      latestValues: latestValues ?? this.latestValues,
    );
  }
}

/// Loads readiness + summary from the backend and the latest local values.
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
    );
    await Future.wait(<Future<void>>[
      _loadReadiness(),
      _loadSummary(),
      _loadLatestValues(),
    ]);
    state = state.copyWith(loading: false);
  }

  Future<void> _loadReadiness() async {
    final ApiResult<ReadinessSnapshot> result = await _repo.latestReadiness();
    switch (result) {
      case ApiOk<ReadinessSnapshot>(:final ReadinessSnapshot data):
        state = state.copyWith(
          noRecords: false,
          offline: false,
          readiness: () => data,
        );
      case ApiErr<ReadinessSnapshot>(:final AppFailure failure):
        _applyFailure(failure, notFoundMeansNoRecords: true);
    }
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
        _applyFailure(failure, notFoundMeansNoRecords: false);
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

  void _applyFailure(
    AppFailure failure, {
    required bool notFoundMeansNoRecords,
  }) {
    if (_isOffline(failure)) {
      state = state.copyWith(offline: true);
      return;
    }
    if (notFoundMeansNoRecords &&
        failure.resolvedCode == AppErrorCode.notFound) {
      state = state.copyWith(noRecords: true, readiness: () => null);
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
