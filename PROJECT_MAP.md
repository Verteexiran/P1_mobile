# PROJECT_MAP.md

## Method

Graphify code-only (v0.9.110). Dart was **parsed successfully** — the graph contains 3317 nodes, 4468 edges, 115 communities, and real Dart entities including `InsightsScreen`, `AppThemeTokens`, `InsightTrendController`, `InsightDto`, and all feature-screen classes.

---

## Folder Structure (`mobile/lib`)

```
mobile/lib/
  app/              → app shell, router (go_router), main widgets
  core/
    errors/         → app_failure.dart, error types
    network/        → api_client.dart, api_config.dart
    theme/          → tokens.dart, theme.dart
    utils/          → jalali_dates.dart, persian_numbers.dart
  design_system/
    components/     → app_button.dart, app_card.dart, app_scaffold.dart,
                      empty_state.dart, friendly_error.dart, status_pill.dart,
                      health_gauge.dart, etc.
    tokens.dart     → AppPageBody, AppRadii, AppSizes, AppSpacing,
                      AppTypeScale, AppColors, AppMotion
  features/
    auth/           → auth_controller.dart, auth_failure.dart,
                      auth_form_widgets.dart, login_screen.dart,
                      otp_screen.dart, sign_up_screen.dart, welcome_screen.dart
    home/           → home_screen.dart, dashboard_controller.dart,
                      metric_bands.dart, metric_ranges.dart,
                      today_at_glance_card.dart, latest_values_card.dart
    insights/       → insights_screen.dart, insight_trend_controller.dart,
                      insight_trend_chart.dart, insight_models.dart
    records/        → records_list_screen.dart, records_list_controller.dart,
                      records_owner.dart, records_catalog.dart,
                      records_providers.dart, health_record_local.dart,
                      health_record_repository.dart
    profile/        → profile_screen.dart, profile_controller.dart,
                      profile_dtos.dart, profile_avatar.dart,
                      profile_edit_screen.dart, profile_repository.dart, profile_validators.dart
    sync/           → sync_controller.dart, sync_engine.dart,
                      sync_providers.dart, sync_repository.dart,
                      sync_lifecycle.dart, sync_meta_store.dart
    onboarding/     → onboarding_screen.dart, onboarding_controller.dart,
                      onboarding_store.dart
    ai/             → ai_screen.dart, ai_controller.dart
    reports/        → report_screen.dart, reports_tab.dart,
                      report_providers.dart, report_period.dart, report_summary.dart
    dev_gallery/    → gallery_screen.dart, gallery_sections.dart
    dev_server_check/ → server_check_screen.dart, server_check_controller.dart
  l10n/             → app_localizations.dart, app_localizations_fa.dart,
                      l10n.dart
  main.dart         → app entry point
```

## Main Modules & Connections

- **App shell** (`app_shell.dart`): Bottom-navigation scaffold using `go_router`'s `StatefulShellRoute`. Holds the current tab index and destination selection handler.
- **Router** (`router.dart`): `GoRouter` with `includeDevRoutes` flag. Auth routes (welcome, sign-up, verify, login) at top level; protected shell with five tabs (home, insights, ai, reports, profile). Each tab maintains its own navigation stack.
- **Design system**: Reusable UI components (`app_button`, `app_card`, `app_scaffold`, `friendly_error`, `status_pill`, `health_gauge`, chip variants) all reference `design_system/tokens.dart` for theming.
- **Core network**: `api_client.dart` handles HTTP (`sendMessage`, `status`, `changes`, `trends`); `api_config.dart` holds base URL and guards.
- **Core theme**: `tokens.dart` defines `AppPageBody`, `AppRadii`, `AppSizes`, `AppSpacing`, `AppTypeScale`, `AppColors`, `AppMotion` — used across the entire app.
- **Core utilities**: `jalali_dates.dart` and `persian_numbers.dart` are imported by many features for date formatting and Persian digit conversion.
- **Riverpod state management**: Throughout — `NotifierProvider`, `StateNotifierProvider`, `watch`/`read` patterns. Example: `insightTrendControllerProvider`, `manualEntryControllerProvider`, `profileRepositoryProvider`.
- **Localization**: `app_localizations.dart` / `app_localizations_fa.dart` shared by all features; `l10n.dart` contains the `AppLocalizations` class.

Top-level import flow:
```
main.dart → app.dart → router.dart → feature screens + design_system
core/ utilities used by multiple features
l10n/ used by every screen
```
## Insights Feature (`mobile/lib/features/insights/`)

| File | Size | Contents |
|---|---|---|
| `insights_screen.dart` | 18,523 | `InsightsScreen` + `_InsightsScreenState`. Reads `insightTrendControllerProvider`. Has metric picker (6 metrics × 3 ranges) and trend card with chart + summary + baseline. Uses `kVisibleMetrics`, `InsightRange.values`. |
| `insight_trend_chart.dart` | 13,506 | `InsightsTrendChart` — renders `MetricSeries` with `Tick` marks. Handles loading/error/empty states. |
| `insight_models.dart` | 837 | `InsightDto`, `InsightSummary`, `InsightChartType`, `InsightRange`, `MetricSeries`, `MetricPoint`, `BaselineStats`, `TrendPoint`. DTOs for server ↔ local sync. |
| `insight_trend_controller.dart` | 4,966 | `InsightTrendController` extending `StateNotifier`. `load(metricType, range)`, `retry()`, `state` → `InsightTrendState` (metricType, range, loading, errorCode, series, baseline). |

**Providers used**: `insightTrendControllerProvider`

**DTOs / Constants used**: `InsightDto`, `InsightSummary`, `InsightChartType`, `InsightRange`, `MetricSeries`, `BaselineStats`, `TrendPoint`, `StatusTone`, `ChangePoint`

**l10n keys used**: `insightsTitle`, `metricHeartRate`, `metricBloodPressure`, `metricGlucose`, `metricWeight`, `metricSpo2`, `metricTemperature`, `metricSteps`, `metricSleep`, `insightsLineLegend`, `insightsChange`, `insightsAvg`, `insightsMin`, `insightsMax`, `insightsCount`, `insightsCoverage`, `insightsNoBaseline`, `insightsNoDataTitle`, `insightsNoDataBody`, `insightsTrendUnknown`, `insightsTrendUp`, `insightsTrendDown`, `insightsTrendFlat`, `errorTitle`, `errorNetwork`, `errorTimeout`, `errorOffline`, `errorUnauthorized`, `errorForbidden`, `errorNotFound`, `errorRateLimited`, `errorServer`, `errorUnknown`, `profileLoadErrorTitle`, `profileLoadErrorBody`, `profileLoadErrorRetry`, `errorRetry`, `routeNotFoundTitle`, `routeNotFoundBody`, `backToHome`, `insightsMetricLabel`, `insightsRangeLabel`, `insightsMetricLabel`, `insightsChange`, `insightsAvg`, `insightsMin`, `insightsMax`, `insightsCount`, `insightsCoverage`, `insightsBaseline`

**Which files import `insights_screen.dart`**:
- `router.dart` (line 21): `import 'package:test_p1/features/insights/insights_screen.dart';`
- From graph analysis: `app_localizations.dart`, `manual_entry_screen.dart`, `today_at_glance_card.dart` connect to `insights_screen.dart` via `AppLocalizations` bridge.

## State Management & Navigation Patterns

- **Riverpod**: `ConsumerWidget`, `ref.read`, `ref.watch`, `NotifierProvider`, `StateNotifierProvider`. Example: `insightTrendControllerProvider` (insights feature), `profileRepositoryProvider` (profile feature), `authRepositoryProvider` (auth feature).
- **go_router**: `GoRouter` with `StatefulShellRoute` for bottom-tab navigation. Routes defined declaratively in `router.dart` — five protected branches (home, insights, ai, reports, profile) plus top-level auth routes. `redirect` gate ensures signed-in users land on Home tab; signed-out users see auth screens.
- **Navigation example**: `context.go(AppRoutes.insights)` from anywhere in the app; tab tapping via `AppShell` → `onDestinationSelected` → `shell.goBranch`.

## Leftovers / Dead Code (do NOT delete)

- `records_list_screen_orig.dart` — original version backup
- `report_screen_backup.dart` — backup copy
- `gen_report.ps1`, `add_section.py`, `write_report.py`, `write_section.py` — utility scripts
- `report_fix.py`, `report_test.txt`, `temp_test.txt`, `testfile.txt` — test artifacts
- `l10n.dart.fixed` — attempted fix file
- Any `*_backup.dart`, `*_orig.dart` files found in the codebase

## Warnings / Problems

- Graphify skill version mismatch: installed 0.9.108, package 0.9.110. Harmless warning; `graphify install --platform copilot` would update.
- 2556 isolated nodes in the graph — possible missing edges; most are AI-Conversation nodes with ≤1 connection.
- No LLM backend configured — communities labeled as placeholders (`Community 0`, `Community 1`, etc.).
- `graphify-out` was initially a 1-byte stray file (deleted in Step 1); Graphify now runs correctly from `E:\1\Test-P1\mobile\lib`.
- Low-cohesion communities (e.g., `app_localizations.dart` cohesion 0.00) suggest the i18n keys could be split into more focused modules.