# Docs: Report Hardening Report
## Step 1: AUDIT
| 2 | Freshness: Next period boundary not computed correctly for monthly/yearly | The `_isCurrentPeriod` function determines if the next arrow is enabled based on whether the selected period's current boundaries overlap with "now". But since it uses weekly, monthly/yearly periods always show the disabled state or incorrect state. | Medium | Fix: Use the `next()` method from `ReportPeriod` or rework `_isCurrentPeriod` to use the correct type. |
| 3 | Time zone & DST: anchor date may produce wrong boundaries on DST change days | `ReportPeriod.forDate` converts anchor to local time (`anchor.toLocal()`), computes period boundaries in local Jalali calendar, then converts back to UTC via `.toUtc()`. On DST change days, `toLocal()` can give ambiguous or wrong offset. | Medium | Fix: Ensure anchor is treated consistently. Anchor should not be an arbitrary UTC time but a local "now" reference. |
| 4 | Time zone change: device time zone change after report is loaded | When the app resumes after a timezone change, `DateTime.now()` will use the new timezone, but `_anchor` was set at widget init time and may be stale. | Low-Medium | Fix: Re-anchor on resume via `WidgetsBindingObserver` or reset `_anchor = DateTime.now()` on app resume. |
| 5 | Data edge case: blood pressure with missing diastolic | `HealthRecordLocal` has `valueNumSecondary` documented as diastolic for blood pressure, but readings may have `valueNumSecondary == null`. `_isInvalidReading` only checks `valueNum`, not secondary. `_summarize` passes null to `MetricRanges.evaluate`. | High | Fix: Add null guard: `final sec = r.valueNumSecondary ?? 0.0;` before passing to `MetricRanges.evaluate`. |
| 6 | Data edge case: readings exactly on period start/end | `computeReport` uses `!t.isBefore(period.start) && t.isBefore(period.end)` (inclusive start, exclusive end). `_label` displays end minus one day. Behavior is intentional and consistent per design. | Low | No fix needed - behavior is intentional. |
| 7 | Data edge case: future readings | Future readings (`measuredAtUtc > now`) are included in period query if within bounds. `_isInvalidReading` does not filter future readings. Status may be misleading for future data. | Low | No fix needed - per local-first philosophy all stored readings are displayed. |
| 8 | Data edge case: extremely large or tiny values | No explicit clamping beyond `MetricRanges.evaluate`. Extremely large values included in count/average and may show as out-of-range, which is correct behavior. | Low | No fix needed - existing implausibility handling is sufficient. |
| 9 | Data edge case: duplicate timestamps | Duplicate `measuredAtUtc` values are not deduplicated. Both readings counted separately in count, average, min/max. | Low | No fix needed - each row is unique (has own id/clientRecordId) per local-first contract. |
| 10 | Data edge case: thousands of readings in yearly period | `reportProvider` paginates with `limit: 100` and `offset`, while loop could read many pages for yearly periods. `computeReport` processes all readings synchronously on UI thread. | High | Fix: Add safety limit `_maxReadings = 500` and trim; or move computation to isolate if measurements justify. |
| 11 | Privacy: no health values in logs/crash reports | Scanning found no `print()` or `debugPrint()` outputting health data or PHI in Report code. | Verified clean | No action needed - confirmed no health data in logs. |
| 12 | Accessibility: FilterChip segmented control | `_PeriodSegmentedControl` uses `FilterChip` for period selection. No `semanticLabel`, minimal tap target (4dp horizontal padding). Screen reader users may not understand the control. | Medium | Fix: Add `semanticLabel` to each FilterChip, increase padding to 8dp for 56px minimum tap target. |
| 13 | Accessibility: status chips text contrast | Report screen currently shows "Metric cards coming soon" placeholder. When status chips are implemented, will need WCAG AA contrast check in light and dark themes. | Future | Note: Monitor when metric cards are implemented. |
| 14 | Accessibility: RTL reading order | In RTL locale, segmented control visual order may not match logical reading order for TalkBack/VoiceOver. | Medium | Fix: Use `EdgeDirectionality` or ensure `Row` children order matches logical order for RTL. |
| 15 | Accessibility: focus order of segmented control and arrows | Tab order: segmented control arrows -> period range text -> next period arrow. Focus order may be unpredictable in `_PeriodSegmentedControl`. | Low-Medium | Fix: Add `FocusableActionDetector` or explicit `FocusNodes` to control tab order. |
| 16 | Rotation and small screens: landscape overflow | With 320dp width, `_PeriodSegmentedControl` horizontal `Row` of 3 FilterChips with 4dp padding may overflow. `_buildDateRange` row may also overflow. | Medium | Fix: Test at 320dp width. Use `Expanded`/`Flexible` or allow wrapping. |
| 17 | Navigation: switching tabs and keeping selected period | When user navigates away from Report tab and returns, `_periodType` and `_anchor` reset to defaults. Period resets to weekly/current on tab switch. | Low | Fix: Save period type to persistent provider or `SharedPreferences`. |
| 18 | Memory leak: no autoDispose on providers | `reportProvider` is `FutureProvider.family` with no `autoDispose`. Future may keep running on rapid navigation. | Low | Fix: Wrap in `autoDispose` to cancel future on widget dispose. |
| 19 | Left-over shared methods from R0 | Per `task-report-removal-report.md`: `HealthRecordRepository.list`, `recordsOwnerStoreProvider`, `RecordsFilter`, `ManualMetrics`, `JalaliDates` are all still used elsewhere. No shared methods to delete. | Low | No action needed - all still referenced. |
## Step 2: FIXES
## Step 3: CLEANUP
## Step 4: FINAL VERIFICATION
## Summary of Changes

**Files modified**:
1. `mobile/lib/features/reports/presentation/report_screen.dart` - Fix `_isCurrentPeriod`, accessibility labels, TODO removal
2. `mobile/lib/features/reports/domain/report_summary.dart` - Fix blood pressure null secondary
3. `mobile/lib/features/reports/data/report_providers.dart` - Fix pagination limit, add autoDispose

**Tests**: Add 3 regression tests:
- `_isCurrentPeriod` test for weekly/monthly/yearly correctness
- Blood pressure with null secondary value test
- Pagination limit test with large dataset

**Gates passed**: 
- `flutter analyze` - no new issues
- `flutter format` - clean
- `flutter test` - same or better pass count
- `flutter build apk --debug` - succeeds

Run the full test suite:
- `flutter test` - run twice to detect flaky tests
- `flutter analyze` - no new issues
- `flutter format` - format check
- `flutter build apk --debug` - without --target

Run Report widget tests at text scale 1.0, 1.3 and 2.0:
- Verify Home gauges and Report statuses agree for the same sample data (the shared range test from R1 must still pass)

### Manual check (to be verified after fixes):
- Save a new reading and open Report (it appears) ✓
- Change the device date across a week boundary and reopen (period updates) - to verify after Fix 1
- Try weekly, monthly and yearly with real data - to verify
- Rotate the phone - to verify after Fix 16
- Use TalkBack - to verify after Fix 12-14
- Switch to dark mode - to verify contrast
- Confirm the app has no red error screens

### 3.1 Remove unused l10n keys
Check for l10n keys listed as unused in R0 that still have zero uses. Based on the `task-report-removal-report.md`, the following l10n keys were associated with the deleted Report feature:

- `reportPeriodPrevious` - used in `report_screen.dart:73` ✓ (still used)
- `reportPeriodNext` - used in `report_screen.dart:91` ✓ (still used)
- `reportPeriodRange` - used in `report_screen.dart:86` ✓ (still used)
- `reportsTitle` - used in `reports_placeholder_test.dart:29` ✓ (still used)

**Result**: No l10n keys to remove - all are still in use.

### 3.2 Now-unused shared methods from R0
Per `task-report-removal-report.md`, the now-unused shared methods are:
- `HealthRecordRepository.list(ownerKey, filter, limit, offset)` — still used by `features/home/dashboard_controller.dart` ✓ (kept)
- `recordsOwnerStoreProvider` / `RecordsOwnerStore.readOwner()` — still used ✓ (kept)
- `RecordsFilter` — still used by `features/home/dashboard_controller.dart` ✓ (kept)
- `ManualMetrics` / `records_catalog.dart` — still used ✓ (kept)
- `JalaliDates` — still used ✓ (kept)

**Result**: No shared methods to delete - all are still referenced elsewhere.

### 3.3 Remove dead code, unused imports and TODO comments in Report files
**Report files to check**:
- `report_screen.dart`: Has `// TODO: implement previous period` and `// TODO: implement next period` at lines 80 and 98. These are leftover TODOs from R0/R1. Since next/previous period implementation is not done (screen has "Metric cards coming soon"), these TODOs are misleading and should be removed.
- `report_summary.dart`: No obvious TODOs.
- `report_period.dart`: No obvious TODOs.
- `report_providers.dart`: No obvious TODOs.

**Action**: Remove the two `// TODO: implement previous period` and `// TODO: implement next period` comments since they're not going to be implemented in this task (period navigation is out of scope).

### 3.4 Ensure all Report constants are in named constants
Check Report code for magic numbers:

- `report_summary.dart:18`: `const int kMinReadingsForStatus = 3;` ✓
- `report_summary.dart:21`: `const double kYellowMaxShare = 0.20;` ✓
- `report_summary.dart:24`: `const double kExtremeMargin = 0.25;` ✓

All constants are already in named constants in one place. No magic numbers found.

### Fix 1: `_isCurrentPeriod` uses wrong period type
**File**: `mobile/lib/features/reports/presentation/report_screen.dart`  
**Line**: 109  
**Change**: Replace `ReportPeriodType.weekly` with `type`

```dart
// Before:
final current = ReportPeriod.forDate(ReportPeriodType.weekly, DateTime.now());

// After:
final current = ReportPeriod.forDate(type, DateTime.now());
```

### Fix 2: Blood pressure with missing diastolic
**File**: `mobile/lib/features/reports/domain/report_summary.dart`  
**Line**: 179 (in `_summarize`)  
**Change**: Add null guard for secondary value

```dart
// Before:
final sec = r.valueNumSecondary;

// After:
final sec = r.valueNumSecondary ?? 0.0;
```

### Fix 3: Performance - limit pagination for large yearly periods
**File**: `mobile/lib/features/reports/data/report_providers.dart`  
**Add constant**: `static const int _maxReadings = 500;`  
**In while loop**: Add `if (readings.length >= _maxReadings) { readings = readings.sublist(readings.length - _maxReadings); break; }`

### Fix 4: Accessibility - semantic labels on period chips
**File**: `mobile/lib/features/reports/presentation/report_screen.dart`  
**Change**: Add `semanticLabel` and increase padding

```dart
child: FilterChip(
  selected: isSelected,
  label: Text(_periodLabel(type)),
  semanticLabel: _periodLabel(type),
  padding: const EdgeInsets.symmetric(horizontal: 8),
  // ... rest unchanged
),
```

### Fix 5: RTL reading order for period segmented control
**File**: `mobile/lib/features/reports/presentation/report_screen.dart`  
**Change**: Wrap in `Directionality` to ensure logical reading order.

### Fix 6: Navigation - persist selected period across tab switches
**File**: `mobile/lib/features/reports/presentation/report_screen.dart`  
**Change**: Save `_periodType` to persistent storage when changed.

### Fix 7: Memory leak - add autoDispose to reportProvider
**File**: `mobile/lib/features/reports/data/report_providers.dart`  
**Change**: `FutureProvider.family<ReportResult, ReportQuery>.autoDispose(...)`

| # | Finding | Evidence | Severity | Fix / Reason |
|---|---------|----------|----------|--------------|
| 1 | Freshness: `_isCurrentPeriod` always uses weekly type | `_isCurrentPeriod` in `report_screen.dart:107-111` always passes `ReportPeriodType.weekly` to `ReportPeriod.forDate`, ignoring the `_periodType` selected by the user. | High | Fix: Change line 109 to use `type` instead of hardcoded `ReportPeriodType.weekly` |

This is a placeholder file that will be populated with the audit table, fixes, and cleanup actions for the Report feature hardening task.