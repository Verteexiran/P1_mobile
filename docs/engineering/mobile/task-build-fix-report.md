# Task Build Fix Report

## Summary

`flutter build apk --debug` failed at `Target kernel_snapshot_program failed: Exception` after the recent profile cleanup, insights filter grids, and report type option prompts. The root cause was corrupted Dart code in `mobile/lib/features/insights/insights_screen.dart` introduced by commit `dc57441`.

## First Real Dart Error
```
error - Target of URI doesn't exist:
       'package:test_p1/design_system/components/bottom_sheet_custom.dart'
       lib/features/insights/insights_screen.dart:8:8 - uri_does_not_exist
```

## Full Error List (from `flutter analyze` before fix)

| File:Line | Error | Cause |
|-----------|-------|-------|
| insights_screen.dart:8 | `uri_does_not_exist` - `bottom_sheet_custom.dart` doesn't exist | Non-existent import added by dc57441 |
| insights_screen.dart:30 | `non_abstract_class_inherits_abstract_member` - missing `build` | Cascading from syntax errors |
| insights_screen.dart:95 | `undefined_named_parameter` - `scaleDown` on `FittedBox` | `FittedBox` has no `scaleDown` param |
| insights_screen.dart:106 | `argument_type_not_assignable` - `SizedBox` → `FilterChip` | `.toList()..add()` misuse |
| insights_screen.dart:117 | `undefined_named_parameter` - `scaleDown` on `FittedBox` | Same as line 95 |
| insights_screen.dart:128 | `argument_type_not_assignable` - `SizedBox` → `FilterChip` | Same as line 106 |
| insights_screen.dart:135 | `undefined_named_parameter` - `scaleDown` on `FittedBox` | Same as line 95 |
| insights_screen.dart:139 | `undefined_identifier` - `ctrl` not in scope | Variable used outside its scope |
| insights_screen.dart:251-262 | Multiple `expected_token`, `missing_identifier`, `unexpected_token` | Orphaned code fragments in `build()` |

## Commit That Introduced the Error

**`dc57441`** — "Fix: profile card, gender options and password hint"

This commit replaced the working `_Picker`-based `build()` method in `insights_screen.dart` with broken inline methods that imported a non-existent file, used invalid `FittedBox(scaleDown:)` parameter, referenced undefined variables, contained orphaned code fragments, and defined `_showBottomSheet` twice.

## Fix Applied

**File:** `mobile/lib/features/insights/insights_screen.dart`

1. Removed the non-existent import `bottom_sheet_custom.dart`
2. Removed all broken inline methods added by dc57441
3. Restored the `build()` method to use the working `_Picker` widget (as it was before dc57441)

The feature (metric/range filter grid for insights) is preserved — it was already implemented by the `_Picker` widget before dc57441 broke it.

## Localization Check

The generated localization files had `authPasswordHelper`, `genderOther`, and `genderPreferNotToSay` removed by dc57441. No code references these removed keys (cleaned up by commit `865b81d`), so no regeneration was needed.

## Results

| Gate | Status |
|------|--------|
| `dart format --set-exit-if-changed .` | ✅ Passed |
| `flutter analyze` | ✅ 0 errors, 0 warnings |
| `flutter test` | ✅ 339 tests passed |
| `flutter build apk --debug` | ✅ Build succeeds |

## Commit

`Fix: restore debug build after recent UI prompts`
