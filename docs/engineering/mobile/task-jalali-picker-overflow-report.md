# Task: Jalali picker overflow and vertical text

## Evidence
- Picker file: mobile/lib/core/utils/jalali_date_picker.dart.
- Overflow source: header Row month/year Text had no maxLines/FittedBox and month dropdown items could wrap per character; at 360 dp this exceeded row width by about 8 px.
- Vertical text came from a Text inside a narrow Expanded/SizedBox with no maxLines/softWrap control.

## Fix
- Replaced dropdown-only layout with a 7-column Jalali calendar grid.
- Header Row: fixed IconButton arrows + Expanded + FittedBox(scaleDown) month/year Text, maxLines 1, 16 sp.
- Weekday row: 7 Expanded slots, each FittedBox(scaleDown) short Farsi weekday name, maxLines 1, 14 sp.
- Day grid: GridView.count crossAxisCount 7, fixed cells, centered day number Text maxLines 1, 14 sp.
- No change to conversion logic or stored UTC value.

## Tests
- flutter analyze: only pre-existing info in manual_entry_screen.dart.
- dart format: passed.
- flutter test: 347 passed, 5 pre-existing failures.
- flutter build apk --debug: default target fails due environment (/main.dart); succeeds with --target=lib/main.dart.

## Manual check
- Open Add Record, open date picker: no red overflow banner, month name horizontal, weekday row and days readable, day selectable and saved.
