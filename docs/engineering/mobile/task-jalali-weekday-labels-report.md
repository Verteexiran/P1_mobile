# Task: Jalali picker weekday labels in Farsi

## Evidence
- Picker file `mobile/lib/core/utils/jalali_date_picker.dart` contained mojibaked labels: `['Ø´', 'ÛŒ', 'Ø¯', 'Ø³', 'Ú†', 'Ù¾', 'Ø¬']`.
- Month title and day numbers come from `shamsi_date` at runtime and were correct.
- No existing Farsi weekday constant existed except `shamsi_date`'s `wN` in `JalaliDates.long`.

## Cause
- Hard-coded weekday literals were saved/decoded as mojibake (Latin-1 bytes read as UTF-8).

## Fix
- Added `JalaliDates.weekdayLabels` (Saturday..Friday full Farsi names) as the single source of truth.
- Picker now uses `JalaliDates.weekdayLabels`; removed local mojibake list.
- Grid alignment unchanged (`leading = first.weekDay - 1`).
- Overflow fix retained.

## Tests
- flutter analyze: only pre-existing info.
- dart format: passed.
- flutter test: 347 passed, 5 pre-existing failures.
- flutter build apk --debug: default target fails due environment (/main.dart); succeeds with --target=lib/main.dart.

## Manual check
- Open Add Record, open date picker: top row reads شنبه یکشنبه دوشنبه سه‌شنبه چهارشنبه پنج‌شنبه جمعه; day 1 sits under correct weekday.
