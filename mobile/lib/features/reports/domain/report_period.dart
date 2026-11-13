/// Pure-Dart report period calculation.
///
/// Periods are calendar-based and computed in the device local time zone.
/// Boundaries are local calendar midnights converted to UTC instants, never
/// fixed 24-hour arithmetic, so DST change days do not shift a period.
///
/// No Flutter imports. Deterministic: `now`/`anchor` is always a parameter.
library;

import 'package:shamsi_date/shamsi_date.dart';

/// The kind of report period.
enum ReportPeriodType { weekly, monthly, yearly }

/// One report period: `[start, end)` in UTC, plus a display label.
///
/// `start` is inclusive and `end` is exclusive. Readings whose
/// `measuredAtUtc` satisfies `start <= measuredAtUtc < end` belong to the
/// period.
class ReportPeriod {
  const ReportPeriod({
    required this.type,
    required this.start,
    required this.end,
    required this.label,
    required this.jalaliYear,
    required this.jalaliMonth,
  });

  final ReportPeriodType type;
  /// Inclusive start instant (UTC).
  final DateTime start;
  /// Exclusive end instant (UTC).
  final DateTime end;
  /// Human display label for the period.
  final String label;
  /// Jalali year of the period start (used for navigation reconstruction).
  final int jalaliYear;
  /// Jalali month of the period start (1-based; for weekly this is the
  /// month of the Saturday that starts the week).
  final int jalaliMonth;

  /// The period of [type] that contains [anchor], interpreted in the device
  /// local time zone.
  factory ReportPeriod.forDate(ReportPeriodType type, DateTime anchor) {
    final local = anchor.toLocal();
    DateTime startLocal;
    DateTime endLocal;
    int jalaliYear;
    int jalaliMonth;

    switch (type) {
      case ReportPeriodType.weekly:
        // Iranian week: Saturday to Friday containing the given date.
        final day = DateTime(local.year, local.month, local.day);
        final offset = (day.weekday + 1) % 7; // Saturday -> 0
        final saturday = day.subtract(Duration(days: offset));
        startLocal = saturday;
        endLocal = saturday.add(const Duration(days: 7));
        final j = Jalali.fromDateTime(saturday);
        jalaliYear = j.year;
        jalaliMonth = j.month;
        break;
      case ReportPeriodType.monthly:
        final j = Jalali.fromDateTime(local);
        jalaliYear = j.year;
        jalaliMonth = j.month;
        final startJ = Jalali(j.year, j.month, 1);
        final endJ = j.month < 12
            ? Jalali(j.year, j.month + 1, 1)
            : Jalali(j.year + 1, 1, 1);
        startLocal = _jalaliLocalMidnight(startJ);
        endLocal = _jalaliLocalMidnight(endJ);
        break;
      case ReportPeriodType.yearly:
        final j = Jalali.fromDateTime(local);
        jalaliYear = j.year;
        jalaliMonth = 1;
        final startJ = Jalali(j.year, 1, 1);
        final endJ = Jalali(j.year + 1, 1, 1);
        startLocal = _jalaliLocalMidnight(startJ);
        endLocal = _jalaliLocalMidnight(endJ);
        break;
    }

    return ReportPeriod(
      type: type,
      start: startLocal.toUtc(),
      end: endLocal.toUtc(),
      label: _label(startLocal, endLocal),
      jalaliYear: jalaliYear,
      jalaliMonth: jalaliMonth,
    );
  }

  /// Local midnight of a Jalali date, as a local `DateTime`. Converting a
  /// calendar date to local midnight and then to UTC is DST-safe because it
  /// uses calendar dates rather than fixed 24-hour arithmetic.
  static DateTime _jalaliLocalMidnight(Jalali j) {
    final g = j.toGregorian();
    return DateTime(g.year, g.month, g.day);
  }

  static String _label(DateTime start, DateTime end) {
    final endMinusOne = end.subtract(const Duration(days: 1));
    return '${_ymd(start)} – ${_ymd(endMinusOne)}';
  }

  static String _ymd(DateTime d) =>
      '${d.year}-${_two(d.month)}-${_two(d.day)}';
  static String _two(int n) => n.toString().padLeft(2, '0');

  /// The previous period (always allowed, no future bound).
  ReportPeriod previous() {
    switch (type) {
      case ReportPeriodType.weekly:
        final prevStartLocal =
            start.toLocal().subtract(const Duration(days: 7));
        return ReportPeriod.forDate(ReportPeriodType.weekly, prevStartLocal);
      case ReportPeriodType.monthly:
        final y = jalaliMonth == 1 ? jalaliYear - 1 : jalaliYear;
        final m = jalaliMonth == 1 ? 12 : jalaliMonth - 1;
        return ReportPeriod.forDate(
          ReportPeriodType.monthly,
          _jalaliLocalMidnight(Jalali(y, m, 1)),
        );
      case ReportPeriodType.yearly:
        return ReportPeriod.forDate(
          ReportPeriodType.yearly,
          _jalaliLocalMidnight(Jalali(jalaliYear - 1, 1, 1)),
        );
    }
  }

  /// The next period, or `null` if it would go beyond the period that
  /// contains [now]. The current period (the one containing `now`) is the
  /// furthest navigable period.
  ReportPeriod? next(DateTime now) {
    final candidate = switch (type) {
      ReportPeriodType.weekly => ReportPeriod.forDate(
        ReportPeriodType.weekly,
        start.toLocal().add(const Duration(days: 7)),
      ),
      ReportPeriodType.monthly => ReportPeriod.forDate(
        ReportPeriodType.monthly,
        jalaliMonth == 12
            ? _jalaliLocalMidnight(Jalali(jalaliYear + 1, 1, 1))
            : _jalaliLocalMidnight(Jalali(jalaliYear, jalaliMonth + 1, 1)),
      ),
      ReportPeriodType.yearly => ReportPeriod.forDate(
        ReportPeriodType.yearly,
        _jalaliLocalMidnight(Jalali(jalaliYear + 1, 1, 1)),
      ),
    };
    final current = ReportPeriod.forDate(type, now);
    return candidate.start.isBefore(current.end) ? candidate : null;
  }
}
