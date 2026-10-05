import 'package:intl/intl.dart';

/// Display helpers for numbers.
///
/// Storage and the API always keep Latin digits. These helpers exist only
/// for the moment a number reaches the screen.
class PersianNumbers {
  const PersianNumbers._();

  static const String _persianDigits = '۰۱۲۳۴۵۶۷۸۹';
  static const String _latinDigits = '0123456789';

  /// Replaces every Latin digit in [input] with its Persian counterpart.
  /// Non-digit characters (including the Latin decimal separator) are
  /// left alone.
  static String toPersian(String input) {
    final StringBuffer out = StringBuffer();
    for (final int rune in input.runes) {
      final String char = String.fromCharCode(rune);
      final int index = _latinDigits.indexOf(char);
      out.write(index == -1 ? char : _persianDigits[index]);
    }
    return out.toString();
  }

  /// Converts [input] to Persian digits.
  static String digits(num input) => toPersian(input.toString());

  /// Formats [value] with [fractionDigits] decimals for display: Persian
  /// digits, the Persian thousands separator (٬) and the Persian decimal
  /// separator (٫).
  static String format(num value, {int fractionDigits = 0}) {
    final String pattern = fractionDigits == 0
        ? '#,##0'
        : '#,##0.${'0' * fractionDigits}';
    return toPersian(NumberFormat(pattern, 'fa').format(value));
  }
}
