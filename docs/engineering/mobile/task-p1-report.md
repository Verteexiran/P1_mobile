# P1 report: shorten reports request button label

Date: 2026-10-17. Read first: `docs/engineering/mobile/rules.md`.

## Change

The new-report sheet submit button (`NewReportForm` row: cancel + request)
showed the 13-char label `درخواست گزارش` with an `add` icon inside a
half-width `Expanded`, so it ellipsized at 360 dp width / 1.3 text scale
(`+ درخواست گزا...`).

- `mobile/lib/l10n/app_fa.arb`: `reportNewRequest` value shortened from
  `درخواست گزارش` to `درخواست` (visible label). New key
  `reportNewRequestSemantic` = `درخواست گزارش` keeps the full phrase for
  screen readers (Farsi only, no hard-coded strings).
- `mobile/lib/l10n/gen/app_localizations.dart` +
  `app_localizations_fa.dart`: regenerated via `flutter gen-l10n`
  (renders the two getters above).
- `mobile/lib/features/reports/new_report_form.dart`: only the request
  `AppButton` changed — `semanticLabel: l.reportNewRequestSemantic`, and the
  row flex rebalanced to `1` (cancel) / `3` (request) so the labeled primary
  action gets the width it needs. Untouched on purpose: `reportsNew`
  (FAB tooltip + empty-state action), `reportNewTitle` (sheet title).
- `mobile/test/reports_request_button_test.dart` (new, 2 widget tests):
  pumps the real `NewReportForm` at 360 dp width with
  `TextScaler.linear(1.3)` in RTL Farsi locale, in both `AppTheme.light`
  and `AppTheme.dark`; asserts visible text is `درخواست`, full phrase is
  not rendered as text, `Semantics(label: درخواست گزارش)` exists, no
  exception, and `RenderParagraph.didExceedMaxLines == false`.

## Packages added

None.

## Commands run (inside `mobile/`)

- `dart format --set-exit-if-changed .` — pass (0 changed).
- `flutter analyze` — pass; only 10 pre-existing `info` lints in
  `lib/core/network/sync_dtos.dart` (`curly_braces_in_flow_control_structures`),
  unrelated to this task.
- `flutter test test/reports_request_button_test.dart` — pass (2/2, light+dark).
- `flutter test test/reports_flow_test.dart test/reports_status_test.dart
  test/reports_markdown_test.dart test/reports_repository_test.dart` — pass.
- `flutter build apk --debug -t lib/main.dart` — pass,
  `build/app/outputs/flutter-apk/app-debug.apk`.

## Test results / known failures

- Full `flutter test`: 278 pass, 2 fail — both reproduced on the pristine
  tree (via `git stash`) so they are pre-existing and unrelated to P1:
  `records_local_test.dart` schema index expectation (expects 3 owner
  indexes, DB creates 4 incl. `idx_records_owner_server`) and
  `app_test.dart` `pumpAndSettle` timeout.
- `flutter build apk --debug` (bare) fails reading `/main.dart` on this
  Windows machine — environment path bug, also unrelated to the change
  (passes with explicit `-t lib/main.dart`).

## Problems / warnings / decisions

- Shortening the label alone was not enough at flex 1:1 or 1:2
  (`didExceedMaxLines == true`); flex 1:3 passes in both themes, so the
  layout part is included.
- No medical interpretation involved; button behavior and backend contract
  untouched. RTL throughout via existing `Directionality` + `AppButton`.
