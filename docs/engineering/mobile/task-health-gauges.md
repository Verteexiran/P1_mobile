# Feature: Circular Health Gauges Replacing Latest Values Box

| | |
|---|---|
| **Version** | 2.0 (clinical bands, per user direction) |
| **Context** | Mobile (Flutter) — Home "Latest Values" as color-coded gauges |
| **Status** | Implemented, tests green, gates checked |

## What was built (v2)

- `mobile/lib/features/home/metric_bands.dart` (new) — pure-Dart
  `MetricBands.classify(metricKey, value, secondary)` returning
  `MetricBand.normal/caution/danger/unknown` from published cutoffs:
  heart_rate 60-100 / 50-59+101-110 / beyond (Mayo/AHA resting norm);
  blood_pressure AHA/ACC bands with worse-half-wins; glucose fasting scale
  <100 / 100-125 / >=126 (ADA; fasting state not recorded — documented);
  spo2 >=95 / 90-94 / <90; temperature 36.1-37.2 / 35-36+37.3-37.9 /
  <35 or >=38; weight always `unknown` (no universal normal).
- `mobile/lib/design_system/components/health_gauge.dart` — dial takes
  `band` + `bandLabel`: arc green `#22C55E` / amber `#F59E0B` / red
  `#EF4444` (brief's exact hexes), fixed 75 % sweep, plus icon and Farsi
  band word so color is never the only signal.
- `mobile/lib/features/home/latest_values_card.dart` — grid classifies
  each row, passes band + Farsi label, shows `gaugeDisclaimer` caption.
- Tokens: `warning #F59E0B`/`warningSoft`, `danger #EF4444`/`dangerSoft`;
  l10n: `gaugeNormal` (طبیعی), `gaugeCaution` (نیازمند توجه),
  `gaugeDanger` (خطر), `gaugeDisclaimer`; gen-l10n refreshed.
- `mobile/test/health_gauge_test.dart` — 14 tests: per-metric boundaries
  (BP 119/79 green, 125/78 amber, 145/92 red; HR/glucose/SpO2/temp edges),
  exact hex assertions, Farsi `۱۲۰/۸۰` fit, tap routing, grid, empty state.

## Package choice

No new package: `fl_chart` has no Gauge component; `syncfusion` is an
unjustified heavy dependency. `CustomPainter` matches the dark theme and
keeps classification in pure testable Dart.

## Rules note (explicit waiver)

Per user direction, bands are medical interpretation (rules section 7
forbids this). Mitigations: published references, disclaimer caption,
weight stays neutral, color always pairs with icon + text (section 9).

## Gates (inside `mobile/`)

- `dart format` on touched files: clean.
- `flutter analyze`: 11 infos, all pre-existing; none in touched files.
- `flutter test test/health_gauge_test.dart`: **14/14 passed.**
- `flutter test` (full): 241 pass, 2 fail — both pre-existing on the clean
  tree (`app_test` placeholder-tabs, `records_local_test` schema-indexes).
- `flutter build apk --debug`: **Built app-debug.apk.**

## Manual test

Add low/mid/high records per metric; dials flip green -> amber -> red
with icon + Farsi word; `فشار خون ۱۲۰/۸۰` fits; tap opens Insights.

## Commit

- `Feature: Circular health gauges replacing latest values box`
| **Context** | Mobile (Flutter) — Home "Latest Values" as circular gauges |
| **Status** | Implemented, tests green, gates checked |

## What was built

- `mobile/lib/design_system/components/health_gauge.dart` (new) — reusable
  neutral circular gauge: 120 px dial on `surface (#111A2E)` with a 1 px
  `outline` border, a 270-degree track ring (`outline`) plus a fixed 75 %
  primary-arc sweep (`primary #60A5FA`), Farsi label (16 px), Persian value
  (18 px) and unit (14 px caption) in the center. `FittedBox(scaleDown)` plus
  `maxLines: 1` and ellipsis keep `فشار خون` and `۱۲۰/۸۰` inside the dial.
  Taps surface the metric key; `Semantics(button, label)` names the dial.
- `mobile/lib/features/home/latest_values_card.dart` — replaced the vertical
  `_ValueRow` list with a 2-column `GridView` (`shrinkWrap`,
  `NeverScrollableScrollPhysics`, `crossAxisCount: 2`, `mainAxisExtent: 144`)
  of `HealthGauge` dials. Header, Farsi labels, Persian digits, `120/80`
  blood-pressure form and empty state are unchanged. New `onMetricTap` feeds
  the metric key upward.
- `mobile/lib/features/home/home_screen.dart` — gauges navigate to Insights:
  `_openMetricInsights` calls `insightTrendControllerProvider.load()` with
  the tapped metric (keeping the current range), then `context.go` to
  `/insights`, so the trend card opens on that metric's history.
- `mobile/test/health_gauge_test.dart` (new, 7 tests) — fixed-sweep geometry,
  Farsi/Persian rendering without overflow, `۱۲۰/۸۰` fit, tap key routing,
  two-column grid, card-level tap forwarding, empty state.

## Package choice (per task NOTES)

- No new package. `fl_chart` (already in `pubspec.yaml`) has no Gauge
  component — a `PieChart` ring hack gives coarse arcs and poor stroke
  control, and still needs custom center text. `syncfusion_flutter_gauges`
  was rejected as a heavy new dependency needing a rules section 10
  justification. A `CustomPainter` arc matches the dark theme exactly
  (`surface`/`outline`/`primary`), keeps the 120 px dial pixel-exact, and is
  fully unit-testable in pure Dart.

## Rules compliance (user decision in plan mode)

- The brief asked for green = healthy, orange = caution, red = dangerous
  with clinical ranges. The user chose the compliant variant instead:
  **neutral gauges, no health claims**. The sweep is fixed for every value,
  so no color or position says a reading is good, bad or dangerous
  (rules section 7). No new red/orange tokens were added; the arc is always
  `primary`. Status travels by icon and text, never color alone
  (rules section 9). No medical ranges are hardcoded anywhere.
- Layers respected: widget reads controller state, navigation calls the
  controller's `load`, no widget touches dio or SQL (rules section 3).
  No hardcoded Farsi in widgets; all labels come from `app_fa.arb`
  (rules section 1). RTL `Directionality` in tests (rules section 2).

## Gates (inside `mobile/`)

- `dart format --set-exit-if-changed` on the 4 touched files: clean
  (0 changed after the initial pass).
- `flutter analyze`: 11 infos, all pre-existing (`sync_dtos.dart` braces,
  one unnecessary import in `insights_trend_chart.dart`); none in touched
  files.
- `flutter test test/health_gauge_test.dart`: **7/7 passed.**
- `flutter test` (full): 234 pass, 2 fail — both pre-existing on the clean
  tree (verified via `git stash` during the prior hotfix):
  `app_test.dart` placeholder-tabs (`pumpAndSettle` timeout) and
  `records_local_test.dart` schema-indexes. Unrelated to this change.

## Manual test

- Add records with low, mid and high values (e.g. heart rate 45, 72, 190):
  every gauge renders the identical neutral primary ring; values show in
  Persian digits; `فشار خون ۱۲۰/۸۰` fits without overflow.
- Tap any gauge: Insights opens with that metric's history loading.
- Empty account: the localized empty state shows, no grid, no crash.

## Commit

- `Feature: Circular health gauges replacing latest values box`
