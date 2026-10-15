import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/analytics/analytics_dtos.dart';
import 'package:test_p1/core/features/analytics/analytics_providers.dart';
import 'package:test_p1/core/network/api_client.dart';

/// The look-back windows the Insights trend card can request. Mirrors the
/// three localized range chips (`insightsRange7/30/90`).
enum InsightRange {
  days7(7),
  days30(30),
  days90(90);

  const InsightRange(this.days);

  final int days;
}

/// Line (bucket averages) or bar (bucket sample counts) rendering of the
/// same loaded series. The task requires both (`fl_chart` only).
enum InsightChartType { line, bar }

/// The state of the Insights trend card: the loaded series plus the range
/// it belongs to, an honest loading flag, and the last failure (if any).
///
/// A refresh that cannot reach the server keeps the last series on screen
/// ([offline] says so) instead of blanking the chart — offline-first,
/// rule 6. The UI shows "insufficient data" for an empty series and never
/// diagnoses anything (rule 7).
class InsightTrendState {
  const InsightTrendState({
    this.range = InsightRange.days30,
    this.metricType = 'heart_rate',
    this.chartType = InsightChartType.line,
    this.loading = false,
    this.offline = false,
    this.errorCode,
    this.series,
  });

  final InsightRange range;
  final String metricType;
  final InsightChartType chartType;
  final bool loading;

  /// The last refresh failed because the device could not be reached.
  /// The previous series stays on screen; the pill says "offline".
  final bool offline;

  /// A backend error code (from ADR-0001) or null. Only set when the last
  /// request failed; cleared on the next success.
  final String? errorCode;

  /// The resolved series for [metricType] over [range], or null while
  /// loading / on the first failure.
  final MetricSeries? series;

  InsightTrendState copyWith({
    InsightRange? range,
    String? metricType,
    InsightChartType? chartType,
    bool? loading,
    bool? offline,
    String? errorCode,
    MetricSeries? series,
    bool clearError = false,
    bool clearSeries = false,
  }) {
    return InsightTrendState(
      range: range ?? this.range,
      metricType: metricType ?? this.metricType,
      chartType: chartType ?? this.chartType,
      loading: loading ?? this.loading,
      offline: offline ?? this.offline,
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      series: clearSeries ? null : (series ?? this.series),
    );
  }
}

/// Controller behind the Insights trend card (rule 3: screens only read
/// providers, never call the repository).
class InsightTrendController extends Notifier<InsightTrendState> {
  @override
  InsightTrendState build() => const InsightTrendState();

  /// Switches the chart rendering without a network call.
  void setChartType(InsightChartType type) {
    if (state.chartType == type) return;
    state = state.copyWith(chartType: type);
  }

  /// Loads trends for the given metric and range. Changing either triggers
  /// exactly one `GET /analytics/trends` call; a network failure keeps the
  /// last series on screen (offline-first) and marks [InsightTrendState.offline].
  Future<void> load({
    required String metricType,
    required InsightRange range,
  }) async {
    state = state.copyWith(
      metricType: metricType,
      range: range,
      loading: true,
      offline: false,
      clearError: true,
      clearSeries: true,
    );

    final repo = ref.read(analyticsRepositoryProvider);
    final result = await repo.trends(metricType: metricType, days: range.days);

    switch (result) {
      case ApiOk<TrendsResponse>(:final data):
        state = state.copyWith(
          loading: false,
          offline: false,
          series: data.first,
          clearError: true,
        );
      case ApiErr<TrendsResponse>(:final failure):
        if (_isOffline(failure)) {
          state = state.copyWith(loading: false, offline: true);
        } else {
          state = state.copyWith(
            loading: false,
            offline: false,
            errorCode: failure.resolvedCode,
          );
        }
    }
  }

  /// Retries the last requested load (metric + range).
  Future<void> retry() =>
      load(metricType: state.metricType, range: state.range);

  static bool _isOffline(AppFailure failure) {
    return switch (failure.resolvedCode) {
      AppErrorCode.network ||
      AppErrorCode.timeout ||
      AppErrorCode.offline => true,
      _ => false,
    };
  }
}

/// The single Insights trend provider.
final insightTrendControllerProvider =
    NotifierProvider<InsightTrendController, InsightTrendState>(
      InsightTrendController.new,
    );
