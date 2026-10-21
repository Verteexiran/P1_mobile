# Report — delete report on long press

## Files created
- `mobile/lib/features/reports/report_delete_sheet.dart` — (none; sheet lives in `reports_screen.dart`)

## Files changed
- `mobile/lib/core/features/reports/report_cache.dart` — added `deleteForOwner` (local cache removal).
- `mobile/lib/features/reports/reports_controller.dart` — added `deleteReport(int id)` (local state + cache; no backend call).
- `mobile/lib/features/reports/report_row.dart` — added `onLongPress`, `Semantics` hint, haptic feedback; tap behaviour unchanged.
- `mobile/lib/design_system/components/app_card.dart` — added optional `onLongPress`.
- `mobile/lib/features/reports/reports_screen.dart` — long-press opens a bottom sheet with "حذف گزارش" (error color) + "انصراف"; confirmation dialog; on confirm removes item.
- `mobile/lib/l10n/app_fa.arb` + generated files — new Farsi keys.

## Packages added
None.

## Backend contract
No DELETE endpoint exists in `docs/api/reports.md`; deletion is local-only. Server copy is kept.

## Commands run (inside mobile/)
- `dart format --set-exit-if-changed .` — PASS (4 files formatted).
- `flutter analyze` — No issues found!
- `flutter test` — All tests passed (339).
- `flutter build apk --debug --target=lib/main.dart` — Built app-debug.apk.

## Decisions
- Local-only removal because backend has no delete endpoint; stated that server copy is kept.
- Haptic via `HapticFeedback.mediumImpact()`; Semantics hint exposed.
- Error color token `context.tokens.error` for destructive action.
