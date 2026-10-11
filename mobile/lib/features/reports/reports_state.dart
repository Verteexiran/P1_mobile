/// F09 state of the reports list tab.
library;

import 'package:test_p1/core/features/reports/report_dtos.dart';

/// Immutable UI state of the reports tab.
class ReportsListState {
  const ReportsListState({
    this.loading = true,
    this.items = const <ReportMetadataDto>[],
    this.hasMore = false,
    this.offline = false,
    this.errorCode,
    this.requesting = false,
  });

  final bool loading;
  final List<ReportMetadataDto> items;
  final bool hasMore;

  /// The last refresh failed because the device could not be reached.
  /// The previous list stays on screen.
  final bool offline;

  /// A backend error code (resolved) or null.
  final String? errorCode;

  /// A `POST /reports` request is in flight; the sheet button spins.
  final bool requesting;

  ReportsListState copyWith({
    bool? loading,
    List<ReportMetadataDto>? items,
    bool? hasMore,
    bool? offline,
    String? Function()? errorCode,
    bool? requesting,
  }) {
    return ReportsListState(
      loading: loading ?? this.loading,
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      offline: offline ?? this.offline,
      errorCode: errorCode != null ? errorCode() : this.errorCode,
      requesting: requesting ?? this.requesting,
    );
  }
}
