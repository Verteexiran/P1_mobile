# TEST P1 report — minimal latest-values gauges on Home

Replaced the heavy latest-values presentation (315 px pill rows, per-row hint,
recorded-time line) with a compact "latest values" grid: 84 dp full-circle
status rings, three per row, a title row, and a details bottom sheet.
Presentation only — `MetricRanges`/`MetricBands` classification logic is
untouched. Environment: Windows 11, Flutter 3.47.6 / Dart 3.13.5.

## What was built

### `health_gauge.dart` — full rewrite (presentation only)

- Fixed geometry in `HealthGaugeGeometry`: 84 dp diameter, 6 dp stroke,
  18 dp badge (12 dp icon), 240 ms color cross-fade.
- The ring is one `AnimatedContainer` with a circular `Border.all` — no
  `CustomPainter`, no partial arc; a full ring is the status signal.
- Ring color per status from theme tokens via
  `HealthGaugeBandStyle.colorOfStatus`: normal → success, attention →
  warning, danger (incl. implausible) → error, none → outlineStrong.
- Icon-only badge on the ring edge via `iconOfStatus` (check /
  priority_high / error_outline / none) so color is never the only signal.
- Center shows the Persian value plus unit only (FittedBox scale-down);
  the metric name sits under the ring. Old pill/hint/date row removed.
- Tile keeps `Semantics(button, label: 'name, value unit, status')` and
  an `InkWell` tap target (min 56×56, matching the app's tap floor).
- Legacy `colorOf`/`iconOf(MetricBand)` kept for dark-palette pins.

### `latest_values_card.dart` — compact card

- H4 title row ("آخرین مقادیر") — `AppTypeScale.h4` added to `tokens.dart`.
- Tiles in a centered `Wrap` (3 per row at 360 dp via `LayoutBuilder`,
  `WrapAlignment.center`, `AppSpacing.lg` spacing); old pill layout gone.
- Temperature unit normalized to `°C` (`_displayUnit`); other units pass
  through verbatim.
- Tap opens a details bottom sheet: metric name (H4), value + unit, status
  word, Jalali recorded date, the implausible check-value hint when
  applicable, and — when `onMetricTap` is wired — a "مشاهده روند"
  (`gaugeViewTrend`, new fa string) button that pops the sheet and
  forwards the metric key.

### Tests — `test/health_gauge_test.dart` rewritten (25 tests)

- ring geometry pins (84/6/18/240 ms + legacy band color pins)
- ring color per status in light and dark themes (token equality)
- badge icons per status; full-circle `BoxDecoration` and no arc painter
  scoped inside the ring (Material's own ink `CustomPaint` excluded)
- minimal tile content (value/unit/badge/name only; pill-era artifacts
  absent) and a no-range tile with zero badge icons
- semantics label carries name, value, unit, status word; button flag
- 3-per-row layout: 1–7 tiles centered without overflow, 5 metrics land
  3+2, H4 title + single disclaimer, empty-state caption, `°C` display
- bottom sheet: opens on tap with value/date/status + trend button, trend
  button reports the metric key and closes, hidden without `onMetricTap`,
  implausible danger shows the check-value hint
- no overflow at 360 dp with 1.3×/1.5× text scale

## Validation

- `dart format` + `flutter analyze` clean on all gauge files
  (`tokens.dart`, `health_gauge.dart`, `latest_values_card.dart`,
  `health_gauge_test.dart`).
- `flutter test test/health_gauge_test.dart` → 25/25 pass.
- Full suite: 276 pass, 2 fail — both pre-existing and unrelated:
  - `records_local_test` "schema (v1) … three owner indexes": committed
    HEAD already creates a fourth index (`idx_records_owner_server`,
    added in F09) while the test still expects three.
  - `app_test` "every tab shows a localized placeholder screen":
    `pumpAndSettle` times out on tab 2 (AI) — its `_Loading`
    `CircularProgressIndicator` never settles in the test environment.
    Diagnostic run confirmed tabs 0/1/3/4 settle; `ai_screen.dart`'s
    uncommitted diff is formatting-only, so the hang predates this task.

## Commit note

Per the reviewer's choice, this commit is a full working-state snapshot on
`master`: the gauge redesign plus the shared tree's other uncommitted work
(sync feature incl. the `local_database.dart` server index, devices screen,
theme toggle, records implausible hints, relative-time l10n, repo-wide
`dart format` sweep, branding assets, and engineering reports). A
gauge-only commit was rejected because the redesign depends on uncommitted
infrastructure (`MetricStatus`/`MetricEvaluation` in
`features/home/domain/metric_ranges.dart`, the token/theme rework) that
does not exist at HEAD. Left untracked on disk: the two `.bak` in-flight
copies under `features/home/` and the root `-1.2.0.tar.gz` archive.
