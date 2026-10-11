/// F09: the report lifecycle the backend reports, with Farsi labels and
/// material icons for the reports tab.
library;

/// The four lifecycle values of the frozen contract (`pending`, `running`,
/// `ready`, `failed`) plus `unknown` for anything unexpected.
///
/// The backend generates synchronously today so stored rows read `ready`;
/// the other values exist for future async work. Anything unexpected
/// (null, empty, a future value) becomes [unknown] so additive enum growth
/// never crashes the UI (rules 4: every enum switch has a default arm).
enum ReportStatus { pending, running, ready, failed, unknown }

extension ReportStatusParsing on ReportStatus {
  /// Maps the backend string to the enum. Unknown names collapse to
  /// [ReportStatus.unknown].
  static ReportStatus fromName(String? name) {
    if (name == null || name.isEmpty) return ReportStatus.unknown;
    return switch (name) {
      'pending' => ReportStatus.pending,
      'running' => ReportStatus.running,
      'ready' => ReportStatus.ready,
      'failed' => ReportStatus.failed,
      _ => ReportStatus.unknown,
    };
  }
}
