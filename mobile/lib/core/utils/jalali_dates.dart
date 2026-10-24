import 'package:shamsi_date/shamsi_date.dart';

import 'persian_numbers.dart';

/// Display helpers for Jalali (Shamsi) dates.
///
/// Storage and the API always keep ISO-8601 UTC. These helpers exist only
/// for the moment a date reaches the screen.
class JalaliDates {
  const JalaliDates._();

  /// Formats [utc] as a Jalali date, e.g. `Û±Û´Û°Û´/Û°Û·/Û±Û´`.
  static String date(DateTime utc) {
    final Jalali jalali = Jalali.fromDateTime(utc.toLocal());
    final StringBuffer out = StringBuffer()
      ..write(jalali.formatter.yyyy)
      ..write(jalali.formatter.sep)
      ..write(jalali.formatter.mm)
      ..write(jalali.formatter.sep)
      ..write(jalali.formatter.dd);
    return PersianNumbers.toPersian(out.toString());
  }

  /// Formats [utc] as a Jalali date with a Persian month name and weekday,
  /// e.g. `Ø´Ù†Ø¨Ù‡ Û±Û´ Ù…Ù‡Ø± Û±Û´Û°Û´`.
  static String long(DateTime utc) {
    final Jalali jalali = Jalali.fromDateTime(utc.toLocal());
    final String text =
        '${jalali.formatter.wN} ${jalali.formatter.d} '
        '${jalali.formatter.mN} ${jalali.formatter.yyyy}';
    return PersianNumbers.toPersian(text);
  }

  /// Formats [utc] as a Jalali date and 24-hour time, e.g. `Û±Û´Û°Û´/Û°Û·/Û±Û´ Û°Û¹:Û³Û°`.
  static String dateTime(DateTime utc) {
    final Jalali jalali = Jalali.fromDateTime(utc.toLocal());
    final StringBuffer out = StringBuffer()
      ..write(jalali.formatter.yyyy)
      ..write(jalali.formatter.sep)
      ..write(jalali.formatter.mm)
      ..write(jalali.formatter.sep)
      ..write(jalali.formatter.dd)
      ..write(' ')
      ..write(jalali.formatter.tHH)
      ..write(':')
      ..write(jalali.formatter.tMM);
    return PersianNumbers.toPersian(out.toString());
  }

  /// Parses an ISO-8601 UTC string coming from the API or the local
  /// database and returns the same Jalali display strings.
  static String fromIso(String iso8601Utc, {bool withTime = false}) {
    final DateTime parsed = DateTime.parse(iso8601Utc);
    return withTime ? dateTime(parsed) : date(parsed);
  }

  /// Converts a Jalali date to the Gregorian UTC DateTime used for storage.
  static DateTime jalaliToGregorian(int year, int month, int day) {
    return Jalali(year, month, day).toUtcDateTime();
  }

  /// Alias for [jalaliToGregorian].
  static DateTime toGregorian(int year, int month, int day) =>
      jalaliToGregorian(year, month, day);

  /// Alias for [jalaliToGregorian].
  static DateTime fromJalali(int year, int month, int day) =>
      jalaliToGregorian(year, month, day);

  /// Converts a Gregorian (or any) DateTime to its Jalali representation.
  static Jalali gregorianToJalali(DateTime utc) =>
      Jalali.fromDateTime(utc.toLocal());

  /// Alias for [gregorianToJalali].
  static Jalali toJalali(DateTime utc) => gregorianToJalali(utc);

  /// Farsi weekday labels, Saturday..Friday.
  static const List<String> weekdayLabels = <String>[
    'شنبه',
    'یکشنبه',
    'دوشنبه',
    'سه‌شنبه',
    'چهارشنبه',
    'پنج‌شنبه',
    'جمعه',
  ];
}
