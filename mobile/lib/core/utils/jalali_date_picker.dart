import 'package:flutter/material.dart';

import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/tokens.dart';

import 'package:shamsi_date/shamsi_date.dart';

/// Shows a Jalali (Shamsi) date picker and returns the chosen date as a
/// Gregorian UTC [DateTime] at midnight. Returns null on cancel.
Future<DateTime?> showJalaliDatePicker({
  required BuildContext context,
  DateTime? initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
}) async {
  final DateTime now = DateTime.now();
  final DateTime effectiveLast =
      lastDate ?? DateTime(now.year, now.month, now.day);
  final DateTime effectiveFirst = firstDate ?? DateTime(2000);
  DateTime seed = initialDate ?? now;
  if (seed.isAfter(effectiveLast)) seed = effectiveLast;
  if (seed.isBefore(effectiveFirst)) seed = effectiveFirst;

  Jalali initialJalali = JalaliDates.gregorianToJalali(seed.toUtc());
  return showDialog<DateTime>(
    context: context,
    builder: (BuildContext context) {
      return _JalaliDatePickerDialog(
        initial: initialJalali,
        firstYear: JalaliDates.gregorianToJalali(effectiveFirst.toUtc()).year,
        lastYear: JalaliDates.gregorianToJalali(effectiveLast.toUtc()).year,
      );
    },
  );
}

class _JalaliDatePickerDialog extends StatefulWidget {
  const _JalaliDatePickerDialog({
    required this.initial,
    required this.firstYear,
    required this.lastYear,
  });

  final Jalali initial;
  final int firstYear;
  final int lastYear;

  @override
  State<_JalaliDatePickerDialog> createState() =>
      _JalaliDatePickerDialogState();
}

class _JalaliDatePickerDialogState extends State<_JalaliDatePickerDialog> {
  late int _year;
  late int _month;
  late int _day;

  @override
  void initState() {
    super.initState();
    _year = widget.initial.year;
    _month = widget.initial.month;
    _day = widget.initial.day;
  }

  int _daysInMonth(int year, int month) {
    // Jalali month lengths: first 6 months 31, next 5 30, last 29/30.
    if (month <= 6) return 31;
    if (month <= 11) return 30;
    // Esfand
    final bool leap = Jalali(year, 1, 1).isLeapYear();
    return leap ? 30 : 29;
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final int dim = _daysInMonth(_year, _month);
    if (_day > dim) _day = dim;

    final List<DropdownMenuItem<int>> years = <DropdownMenuItem<int>>[
      for (int y = widget.firstYear; y <= widget.lastYear; y++)
        DropdownMenuItem<int>(
          value: y,
          child: Text(PersianNumbers.toPersian(y.toString())),
        ),
    ];
    final List<DropdownMenuItem<int>> months = <DropdownMenuItem<int>>[
      for (int m = 1; m <= 12; m++)
        DropdownMenuItem<int>(
          value: m,
          child: Text(
            PersianNumbers.toPersian(Jalali(_year, m, 1).formatter.mN),
          ),
        ),
    ];
    final List<DropdownMenuItem<int>> days = <DropdownMenuItem<int>>[
      for (int d = 1; d <= dim; d++)
        DropdownMenuItem<int>(
          value: d,
          child: Text(PersianNumbers.toPersian(d.toString())),
        ),
    ];

    return AlertDialog(
      backgroundColor: isDark
          ? context.tokens.surfaceElevated
          : context.tokens.surfaceElevated,
      title: const Icon(Icons.calendar_today),
      content: Row(
        children: <Widget>[
          Expanded(
            child: DropdownButton<int>(
              value: _year,
              items: years,
              onChanged: (int? v) => setState(() => _year = v ?? _year),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: DropdownButton<int>(
              value: _month,
              items: months,
              onChanged: (int? v) => setState(() => _month = v ?? _month),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: DropdownButton<int>(
              value: _day,
              items: days,
              onChanged: (int? v) => setState(() => _day = v ?? _day),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Icon(Icons.close),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context)
                .pop(JalaliDates.jalaliToGregorian(_year, _month, _day));
          },
          child: const Icon(Icons.check),
        ),
      ],
    );
  }
}
