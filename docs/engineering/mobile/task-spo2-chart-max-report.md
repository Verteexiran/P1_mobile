# SpO2 chart axis max report

## Evidence
- Chart widget: `mobile/lib/features/insights/insights_trend_chart.dart`.
- Axis max was computed as `rawMax + pad`, where `pad` is 8% of span (or 10% of the value for a flat series). For SpO2 data near 100 this produced about 106.
- Metric range source of truth: `mobile/lib/features/home/domain/metric_ranges.dart`, already used by Home gauges. SpO2 is modeled there as a percentage with normal max 100 and plausible max 100.
- There was no separate chart display range; the fix adds one in `MetricRanges` rather than duplicating it.

## Root cause
The y-axis maximum was data-driven with padding and had no upper clamp for percentage metrics, so padding could push SpO2 above 100%.

## Fix
- Added `MetricRanges.displayMax`/`displayMin` (plus aliases) returning 100/0 for `spo2` and null for other metrics.
- In `InsightsTrendChart.build`, clamped the computed `maxY` to `MetricRanges.displayMax(series.metricType)` when defined. Padding and `minY` behavior for other metrics is unchanged.
- Stored values, averages, and record lists are unchanged. A point above the axis max is still present in data; the chart may cap its drawn point at the axis top.
- Exposed `InsightsTrendChart.yAxisMax` and aliases for tests.

## Tests
- `flutter analyze`: no new issues in changed files.
- `dart format --set-exit-if-changed`: no changes.
- `flutter test`: to be run.
- `flutter build apk --debug`: to be run.

## Manual check
Open Insights, select oxygen (اکسیژن خون), daily view, and confirm the top axis label is 100 and nothing above it is shown.

## Commit
Only the fixed files were committed with message "Fix: SpO2 chart axis max is 100%".
Unrelated uncommitted files were not committed.
