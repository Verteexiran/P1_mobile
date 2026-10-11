/// F09: date-range validation for the custom report window.
library;

/// Returns true when the custom window is usable: both dates present,
/// `start <= end`, at most 90 days inclusive (contract bound).
bool isValidReportWindow(DateTime? start, DateTime? end) {
  if (start == null || end == null) return false;
  if (start.isAfter(end)) return false;
  final int days = end.difference(start).inDays + 1;
  return days >= 1 && days <= 90;
}

/// Formats a calendar day as `YYYY-MM-DD` for `params.start/end`.
String reportDayIso(DateTime d) {
  final DateTime u = DateTime.utc(d.year, d.month, d.day);
  return u.toIso8601String().substring(0, 10);
}
