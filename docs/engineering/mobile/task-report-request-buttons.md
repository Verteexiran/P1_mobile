# Report — equal width report sheet buttons

## Files changed
- `mobile/lib/features/reports/new_report_form.dart` — bottom action row now uses
  `Expanded(flex: 1)` for both cancel and request, with a 12 dp
  (`AppSpacing.md`) gap. Both `AppButton`s use `expand: true` so each fills its
  half. Variants unchanged (cancel `text`, request `primary`).
- `mobile/lib/design_system/components/app_button.dart` — wrapped each label
  `Text` in `FittedBox(fit: BoxFit.scaleDown)` as a safety net while keeping
  `maxLines: 1` and `TextOverflow.ellipsis`. Min height and styles unchanged.

## Files created
- `docs/engineering/mobile/task-report-request-buttons.md` — this report.

## Packages added
None.

## Backend contract
No change.

## Commands run (inside mobile/)
- `dart format --set-exit-if-changed .` — PASS (2 files formatted).
- `flutter analyze` — No issues found!
- `flutter test` — All tests passed (339).
- `flutter build apk --debug --target=lib/main.dart` — Built app-debug.apk.

## Decisions
- Request button keeps short visible label `درخواست` (`l.reportNewRequest`) and
  full Semantics label `درخواست گزارش` (`l.reportNewRequestSemantic`).
- `FittedBox(scaleDown)` scales the label down rather than clipping, while the
  existing ellipsis remains as a last-resort fallback.
- Button min height left at 64 dp (>= 56 dp rule) to satisfy existing
  `design_system_test.dart` expectations.
"""