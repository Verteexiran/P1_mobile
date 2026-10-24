import 'package:flutter/material.dart';

import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';

import 'package:shamsi_date/shamsi_date.dart';

const List<String> _weekdayShort = <String>['Ø´', 'ÛŒ', 'Ø¯', 'Ø³', 'Ú†', 'Ù¾', 'Ø¬'];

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

  final Jalali initialJalali = JalaliDates.gregorianToJalali(seed.toUtc());
  return showDialog<DateTime>(
    context: context,
    builder: (BuildContext context) {
      return _JalaliDatePickerDialog(
        initial: initialJalali,
        firstYear: JalaliDates.gregorianToJalali(effectiveFirst.toUtc()).year,
        lastYear: JalaliDates.gregorianToJalali(effectiveLast.toUtc()).year,
        firstDate: effectiveFirst,
        lastDate: effectiveLast,
      );
    },
  );
}

class _JalaliDatePickerDialog extends StatefulWidget {
  const _JalaliDatePickerDialog({
    required this.initial,
    required this.firstYear,
    required this.lastYear,
    required this.firstDate,
    required this.lastDate,
  });

  final Jalali initial;
  final int firstYear;
  final int lastYear;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<_JalaliDatePickerDialog> createState() =>
      _JalaliDatePickerDialogState();
}

class _JalaliDatePickerDialogState extends State<_JalaliDatePickerDialog> {
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    _year = widget.initial.year;
    _month = widget.initial.month;
  }

  bool _inRange(int day) {
    final DateTime g = JalaliDates.jalaliToGregorian(_year, _month, day);
    return !g.isBefore(widget.firstDate.toUtc()) &&
        !g.isAfter(widget.lastDate.toUtc());
  }

  void _changeMonth(int delta) {
    int y = _year;
    int m = _month + delta;
    while (m < 1) {
      m += 12;
      y -= 1;
    }
    while (m > 12) {
      m -= 12;
      y += 1;
    }
    if (y < widget.firstYear || y > widget.lastYear) return;
    setState(() {
      _year = y;
      _month = m;
    });
  }

  int _daysInMonth(int year, int month) {
    if (month <= 6) return 31;
    if (month <= 11) return 30;
    final bool leap = Jalali(year, 1, 1).isLeapYear();
    return leap ? 30 : 29;
  }

  int _leadingEmptyCells() {
    final Jalali first = Jalali(_year, _month, 1);
    return first.weekDay - 1;
  }

  @override
  Widget build(BuildContext context) {
    final int dim = _daysInMonth(_year, _month);
    final int leading = _leadingEmptyCells();
    final int totalCells = leading + dim;
    final int rows = (totalCells / 7).ceil();
    final int cellCount = rows * 7;

    return AlertDialog(
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _changeMonth(-1),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      PersianNumbers.toPersian(
                        "${Jalali(_year, _month, 1).formatter.mN} $_year",
                      ),
                      maxLines: 1,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _changeMonth(1),
                ),
              ],
            ),
            Row(
              children: <Widget>[
                for (final String w in _weekdayShort)
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        w,
                        maxLines: 1,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
              ],
            ),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: <Widget>[
                for (int i = 0; i < cellCount; i++)
                  if (i < leading || i >= leading + dim)
                    const SizedBox.shrink()
                  else
                    Builder(
                      builder: (BuildContext context) {
                        final int day = i - leading + 1;
                        final bool enabled = _inRange(day);
                        return InkWell(
                          onTap: enabled
                              ? () {
                                  Navigator.of(context).pop(
                                    JalaliDates.jalaliToGregorian(
                                      _year,
                                      _month,
                                      day,
                                    ),
                                  );
                                }
                              : null,
                          child: Center(
                            child: Text(
                              PersianNumbers.toPersian(day.toString()),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 14,
                                color: enabled ? null : Colors.grey,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
