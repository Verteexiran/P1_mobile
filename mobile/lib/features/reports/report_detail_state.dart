/// F09 state of the report detail screen.
library;

import 'package:test_p1/core/features/reports/report_dtos.dart';

/// Immutable UI state of the report detail screen.
class ReportDetailState {
  const ReportDetailState({
    this.loading = true,
    this.report,
    this.fromCache = false,
    this.notReady = false,
    this.offline = false,
    this.errorCode,
  });

  final bool loading;
  final ReportReadDto? report;

  /// The body shown comes from the offline cache.
  final bool fromCache;

  /// The report exists but has no readable body yet
  /// (`pending`/`running` with a null body).
  final bool notReady;

  /// The last refresh failed because the device could not be reached.
  final bool offline;

  /// A backend error code (resolved) or null.
  final String? errorCode;

  ReportDetailState copyWith({
    bool? loading,
    ReportReadDto? Function()? report,
    bool? fromCache,
    bool? notReady,
    bool? offline,
    String? Function()? errorCode,
  }) {
    return ReportDetailState(
      loading: loading ?? this.loading,
      report: report != null ? report() : this.report,
      fromCache: fromCache ?? this.fromCache,
      notReady: notReady ?? this.notReady,
      offline: offline ?? this.offline,
      errorCode: errorCode != null ? errorCode() : this.errorCode,
    );
  }
}
