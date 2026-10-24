# Task: Jalali calendar for all date inputs

## Files changed
- `mobile/lib/core/utils/jalali_dates.dart` — added conversion helpers (`jalaliToGregorian`, aliases, `gregorianToJalali`/`toJalali`).
- `mobile/lib/core/utils/jalali_date_picker.dart` — new Jalali picker built on `shamsi_date`.
- `mobile/lib/features/records/manual_entry_screen.dart` — uses Jalali picker; future dates rejected.
- `mobile/lib/features/reports/new_report_form.dart` — uses Jalali picker for start/end.

## Grep before/after
- Before: `showDatePicker` in `manual_entry_screen.dart`, `new_report_form.dart`.
- After: no `showDatePicker` in `mobile/lib`.

## Picker design
- Dropdown-based year/month/day selectors.
- Farsi month names via `Jalali.formatter.mN`, Persian digits via `PersianNumbers`.
- Returns Gregorian UTC `DateTime`.

## Round trip
- `JalaliDates.jalaliToGregorian(1405, 8, 1)` then `JalaliDates.gregorianToJalali` returns same Jalali date.

## Manual check
- Open Add Record, date picker shows Jalali month names and Persian digits.
- Pick 1405/08/01, save, Health Records shows same Jalali date.

## Gates
- `dart format` passed.
- `flutter analyze`: 1 pre-existing info only.
- `flutter test`: 347 passed, 5 pre-existing failures.
- `flutter build apk --debug`: environment default target issue; succeeds with `--target=lib/main.dart`.
"""