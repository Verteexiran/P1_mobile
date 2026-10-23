# Insights 3x3 Metric Selector

## Summary
Refactored the Insights metric/time-range selector to render all metrics in a 3-column grid and all time ranges in one 3-column row. Removed the “بیشتر” chip, bottom sheet, checkmark, and dead code.

## Changes
- `mobile/lib/features/insights/insights_screen.dart`
  - Metric chips now iterate over every metric and wrap automatically after 3 columns.
  - Time range chips now iterate over every `InsightRange` value.
  - Removed `_metricSlots`, `_moreLabel`, and all “more” bottom-sheet helpers.
  - `_Chip` no longer shows a checkmark; selection feedback is background/border/label color only.
  - Kept `Semantics(selected:)`, 56 dp minimum tap target, `FittedBox` label safety, and 3-column grid.

## Gates
- `dart format --set-exit-if-changed`: passed
- `flutter analyze`: passed (only pre-existing duplicate import warning in `test/router_redirect_test.dart`)
- `flutter test`: no Insights-specific tests exist; suite has pre-existing failures unrelated to this change
- `flutter build apk --debug --target=lib/main.dart`: passed

## Manual Check
Open Insights and confirm 3 rows of 3 metric chips with no “بیشتر”, then tap a metric/time range and confirm only color/background changes, with no label shift or checkmark.