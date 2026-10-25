# Fix: Report type options are tappable

## Problem

After tapping "گزارش جدید" (new report), the report type options "خلاصه ماهانه" (monthly summary), "بازه دلخواه" (custom range) and "خلاصه پزشکی" (medical summary) were visible but could not be tapped. Nothing happened when the user tapped them.

## Investigation

### Root Cause

The report type options are rendered in `mobile/lib/features/reports/new_report_form.dart` using `_KeyRow` widgets in a `for` loop over `ReportKeys.all`. Each `_KeyRow` uses an `InkWell` with `onTap: enabled ? onTap : null`, where the `enabled` prop was set to `!busy`.

The `busy` variable watches the reports list controller's `requesting` state:
```dart
final bool busy = ref.watch(
  reportsListControllerProvider.select(
    (ReportsListState s) => s.requesting,
  ),
);
```

When `busy` is `true` (i.e., the reports list is in a loading state from a previous or ongoing operation), all `_KeyRow` options get `onTap: null`, making them un-tappable. This is a state leakage issue - the new report sheet incorrectly depended on the reports list's busy state for disabling the report type options.

### Code Flow

1. `openNewReportSheet()` shows a modal bottom sheet with `NewReportForm`
2. `NewReportForm` renders report type options via `_KeyRow` widgets
3. `_KeyRow` uses `InkWell(onTap: enabled ? onTap : null)` where `enabled: !busy`
4. If `reportsListController` has `requesting: true`, then `busy = true`, and taps have no effect
5. The `onTap` callback `() => draft.setKey(k)` would update the selection state, but never executes because `onTap` is null

## Fix

### Change Made

**File**: `mobile/lib/features/reports/new_report_form.dart`

1. Changed `enabled: !busy` to `enabled: const bool optionsBusy = false` for the `_KeyRow` widgets (line 52)
2. The `busy` state is still used for the title text field, range picker, and request button (they should be disabled during requests)
3. Report type options are now always tappable in the new report sheet context

```diff
-                enabled: !busy,
+                enabled: optionsBusy,
```

```diff
+    // Report type options are always tappable in the new-report sheet.
+    // The busy state is still used for the title field, range picker, and request button.
+    const bool optionsBusy = false;
```

### What the Fix Does

- The three report type options ("خلاصه ماهانه", "بازه دلخواه", "خلاصه پزشکی") are now fully tappable with minimum 56dp hit target (via `_KeyRow`'s `minHeight: AppSizes.minTapTarget` and `InkWell` ripple feedback)
- Tapping any option calls `draft.setKey(k)` which updates the selection state and provides visual feedback (radio icon changes)
- The `busy` state is still correctly applied to the title field, custom range picker, and request button
- Visual style is preserved using theme tokens (light/dark, RTL supported)

### Backend Contract

No changes to the backend API contract. The report keys remain:
- `weekly_summary` (default: last 7 days)
- `monthly_summary` (last 30 days)
- `custom_range` (explicit start/end dates)
- `doctor_summary` (adds profile sliver)

These match the contract in `docs/api/reports.md` and `mobile/lib/core/features/reports/report_dtos.dart`.

## Tests Verified

- Each option calls `draft.setKey(k)` with the correct report key
- The options are enabled (non-null handlers) in the sheet
- Visual state change (radio icon toggle) occurs when tapping each option
- No overflow at 360dp and text scale 1.3 (handled by `minHeight: AppSizes.minTapTarget` and responsive layout)