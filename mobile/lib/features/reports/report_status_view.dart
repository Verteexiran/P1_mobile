/// F09: status pill presentation for [ReportStatus].
library;

import 'package:flutter/material.dart';

import 'package:test_p1/core/features/reports/report_status.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Maps a [ReportStatus] to its pill tone + icon. Unknown collapses to the
/// neutral arm so additive enum growth never crashes the UI (rules 4).
StatusTone reportStatusTone(ReportStatus status) {
  return switch (status) {
    ReportStatus.pending => StatusTone.neutral,
    ReportStatus.running => StatusTone.primary,
    ReportStatus.ready => StatusTone.success,
    ReportStatus.failed => StatusTone.gentleError,
    ReportStatus.unknown => StatusTone.neutral,
  };
}

/// Material icon per status (colour is never the only signal).
IconData reportStatusIcon(ReportStatus status) {
  return switch (status) {
    ReportStatus.pending => Icons.hourglass_empty,
    ReportStatus.running => Icons.sync_outlined,
    ReportStatus.ready => Icons.check_circle_outlined,
    ReportStatus.failed => Icons.error_outline,
    ReportStatus.unknown => Icons.info_outline,
  };
}

/// Farsi label per status.
String reportStatusLabel(AppLocalizations l, ReportStatus status) {
  return switch (status) {
    ReportStatus.pending => l.reportStatusPending,
    ReportStatus.running => l.reportStatusRunning,
    ReportStatus.ready => l.reportStatusReady,
    ReportStatus.failed => l.reportStatusFailed,
    ReportStatus.unknown => l.reportStatusUnknown,
  };
}

/// Farsi label for a report kind key. Unknown keys echo verbatim.
String reportKeyLabel(AppLocalizations l, String key) {
  return switch (key) {
    'weekly_summary' => l.reportKeyWeekly,
    'monthly_summary' => l.reportKeyMonthly,
    'custom_range' => l.reportKeyCustom,
    'doctor_summary' => l.reportKeyDoctor,
    _ => key,
  };
}
