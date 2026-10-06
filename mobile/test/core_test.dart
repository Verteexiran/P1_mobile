import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/l10n/gen/app_localizations.dart';

void main() {
  group('PersianNumbers', () {
    test('converts Latin digits to Persian ones', () {
      expect(PersianNumbers.toPersian('1250'), '۱۲۵۰');
      expect(PersianNumbers.digits(0), '۰');
      expect(PersianNumbers.digits(42), '۴۲');
    });

    test('leaves non-digits untouched', () {
      expect(PersianNumbers.toPersian('report-1250'), 'report-۱۲۵۰');
    });

    test('is idempotent', () {
      const String once = '۱۲۳۴۵';
      expect(PersianNumbers.toPersian(once), once);
    });

    test('groups thousands and keeps the decimal separator Persian', () {
      expect(PersianNumbers.format(1250), '۱٬۲۵۰');
      expect(PersianNumbers.format(12.34, fractionDigits: 1), '۱۲٫۳');
      expect(PersianNumbers.format(0), '۰');
    });
  });

  group('JalaliDates', () {
    // 2025-10-06 UTC is 1404/07/14 in the Jalali calendar.
    final DateTime reference = DateTime.utc(2025, 10, 6, 6, 30);

    test('formats a date in Jalali with Persian digits', () {
      final String formatted = JalaliDates.date(reference);
      expect(formatted, '۱۴۰۴/۰۷/۱۴');
      expect(formatted, isNot(contains('1404')));
    });

    test('formats a long date with a Persian month name', () {
      final String formatted = JalaliDates.long(reference);
      expect(formatted, contains('مهر'));
      expect(formatted, contains('۱۴۰۴'));
    });

    test('formats a date with a 24-hour time', () {
      // The reference is rendered in the device time zone, so only the
      // shape of the result is asserted, not the exact clock reading.
      final String formatted = JalaliDates.dateTime(reference);
      expect(formatted, matches(r'^۱۴۰۴/۰۷/۱۴ [۰-۹]{2}:[۰-۹]{2}$'));
    });

    test('parses the ISO-8601 UTC strings storage and the API use', () {
      expect(
        JalaliDates.fromIso('2025-10-06T00:00:00Z'),
        JalaliDates.date(DateTime.utc(2025, 10, 6)),
      );
      expect(
        JalaliDates.fromIso('2025-10-06T06:30:00Z', withTime: true),
        JalaliDates.dateTime(DateTime.utc(2025, 10, 6, 6, 30)),
      );
    });

    test('keeps ISO-8601 UTC in storage, not the Jalali string', () {
      const String stored = '2025-10-06T06:30:00Z';
      expect(DateTime.parse(stored).isUtc, isTrue);
      expect(JalaliDates.fromIso(stored), '۱۴۰۴/۰۷/۱۴');
    });
  });

  group('AppFailure', () {
    late AppLocalizations l10n;

    setUpAll(() async {
      l10n = await AppLocalizations.delegate.load(const Locale('fa', 'IR'));
    });

    test('maps every backend code to a Farsi message', () {
      const List<String> codes = <String>[
        'validation_error',
        'unauthorized',
        'forbidden',
        'not_found',
        'method_not_allowed',
        'conflict',
        'rate_limited',
        'internal_error',
        'not_implemented',
      ];
      for (final String code in codes) {
        final AppFailure failure = AppFailure.fromCode(code);
        final String message = failure.message(l10n);
        expect(message, isNotEmpty, reason: code);
        // No English backend text ever reaches the screen.
        expect(message, isNot(contains('error')));
      }
    });

    test('falls back to the unknown message for an unrecognized code', () {
      final AppFailure failure = AppFailure.fromCode(
        'something_new_from_the_backend',
      );
      expect(failure, isA<UnknownFailure>());
      expect(failure.resolvedCode, AppErrorCode.unknown);
      expect(failure.message(l10n), l10n.errorUnknown);
    });

    test('never exposes the raw backend message', () {
      const AppFailure failure = ValidationFailure(
        requestId: '4f7b1c9a0d2e4f56',
        statusCode: 422,
        fieldErrors: <String>['email'],
      );
      expect(failure.requestId, '4f7b1c9a0d2e4f56');
      expect(failure.toString(), isNot(contains('4f7b1c9a')));
    });
  });
}
