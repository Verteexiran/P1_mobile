# Report removal — old Report code deleted, Report tab kept as placeholder

**Task:** TEST R0 — Mobile task. Safely remove the old Report feature's code so a new Report can be built cleanly.
**Branch:** `redesign-wip`
**Working directory:** `mobile/`
**Commit message:** `Remove old Report code, keep Report tab placeholder`

---

## Working tree state before deletion (safety rule)

`git status --porcelain` was recorded before any deletion. The tree already
contained many unrelated uncommitted edits from the redesign work in progress
(backend, android, ios, auth, home, insights, profile, design_system, l10n gen
files, pubspec, and several test files). Per the safety rule, none of those were
reverted, reformatted, or committed. Only the hunks belonging to this task were
staged and committed.

The Report feature files themselves had only trivial pre-existing uncommitted
edits:
- `mobile/lib/features/reports/presentation/reports_tab.dart`: the committed
  file had no trailing newline; the working tree added one. This formatting
  hunk is unrelated to the task but is subsumed by the full body rewrite
  required for the placeholder (the task cannot be completed without modifying
  this file). It is documented here and committed together with the placeholder
  body.

---

## Step 1: Dependency map (written before any deletion)

For every Report file, symbol, l10n key and test, who uses it (whole project:
`lib`, `test`, generated `*.g.dart`/`*.freezed.dart`, arb files) and the
verdict.

### Source files

| File | Symbol | Who uses it | Verdict | Disposition |
|------|--------|-------------|---------|-------------|
| `lib/features/reports/presentation/reports_tab.dart` | `ReportsTab` | `lib/app/router.dart` (route `/reports`, tab position 4); deleted `test/reports/reports_tab_test.dart` | KEPT (task file) | Body replaced with themed placeholder; class name, route and tab position unchanged |
| `lib/features/reports/presentation/weekly_report_screen.dart` | `WeeklyReportScreen`, `_ReportView`, `_MetricCard`, `_ReasonCard`, `_ErrorView`, `metricDisplayName`, `weeklyReportProvider` | Only `reports_tab.dart` (navigation on tap) and deleted report tests | REPORT-ONLY | Deleted |
| `lib/features/reports/data/weekly_report_loader.dart` | `loadWeeklyReport` | Only `weekly_report_screen.dart` (`weeklyReportProvider`) and deleted `weekly_report_loader_test.dart` | REPORT-ONLY | Deleted |
| `lib/features/reports/domain/weekly_report.dart` | `WeeklyReport`, `WeeklyReportResult`, `WeeklyMetricBlock`, `WeeklyDailyPoint`, `WeeklyLimitation`, `kTehranOffset`, helpers `_tehranDate`, `_two`, `_latestDisplay`, `_compact` | Only `weekly_report_loader.dart`, `weekly_report_screen.dart`, and deleted report tests | REPORT-ONLY | Deleted |
| `lib/features/reports/data/` (dir) | — | Held only `weekly_report_loader.dart` | REPORT-ONLY | Directory removed (empty) |
| `lib/features/reports/domain/` (dir) | — | Held only `weekly_report.dart` | REPORT-ONLY | Directory removed (empty) |
### Tests

| File | Symbols | Who uses it | Verdict | Disposition |
|------|---------|-------------|---------|-------------|
| `test/reports/reports_tab_test.dart` | — | Standalone report test | REPORT-ONLY | Deleted (2 tests) |
| `test/reports/weekly_report_loader_test.dart` | `loadWeeklyReport`, `WeeklyReportResult` | Standalone report test | REPORT-ONLY | Deleted (4 tests) |
| `test/reports/weekly_report_test.dart` | `WeeklyReport.compute`, `WeeklyMetricBlock`, `WeeklyDailyPoint`, `WeeklyLimitation` | Standalone report test | REPORT-ONLY | Deleted (remaining report tests) |
| `test/reports/` (dir) | — | Held only the 3 report test files | REPORT-ONLY | Directory removed (empty) |
| `test/reports_placeholder_test.dart` | — | New task test | NEW | Added (2 widget tests) |

Total report-only tests removed: **17** (suite went 345 → 330 after adding the
2 new placeholder/nav tests).

### l10n keys (report-related)

| Key | Who uses it | Verdict | Disposition |
|-----|-------------|---------|-------------|
| `navReports` | `lib/app/app_shell.dart` (nav bar label, tab index 4) | SHARED — tab title | Kept, never deleted |
| `reportsTitle` | `lib/features/reports/presentation/reports_tab.dart` (kept placeholder) | REPORT-ONLY (still used by kept tab) | Kept |
| `weeklyReportItem` | Only deleted `reports_tab.dart` + deleted test | Unused now | Left in place for R3 |
| `weeklyReportTitle` | Only deleted `weekly_report_screen.dart` | Unused now | Left in place for R3 |
| `weeklyReportPeriod` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportRecordCount` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportMetricCount` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportInformational` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportCoveragePartial` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportNoRecordsTitle` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportNoRecordsBody` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportNoMetricBlocksTitle` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportNoMetricBlocksBody` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportDisclaimer` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportErrorTitle` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportErrorBody` | Only deleted screen | Unused now | Left in place for R3 |
| `weeklyReportErrorRetry` | Only deleted screen | Unused now | Left in place for R3 |
| `metricHeartRate`…`metricSleep`, `metricUnknown` | SHARED: `lib/features/home/latest_values_card.dart`, `home/today_at_glance_card.dart`, `insights/insights_screen.dart`, `records/manual_entry_screen.dart`, `records/records_list_screen.dart` (plus deleted report screen) | SHARED | Kept untouched |

Per rules.md step 5: no Report-related key was deleted because rules.md does not
document how to regenerate l10n (and rule 10 bans code generation). All keys
remain in `app_fa.arb`; the unused report keys are listed above for R3. The tab
title key `navReports` was never touched.
### Shared items protected (NOT deleted or changed)

The following shared symbols were referenced by the old Report code but are used
by other features, so they were intentionally left untouched. None were deleted
even though the old Report was a caller:
- `lib/features/records/data/health_record_repository.dart` — `list`/`count`/DAOs (still used by `features/home/dashboard_controller.dart`, sync engine, etc.)
- `lib/features/records/data/records_owner.dart` / `recordsOwnerStoreProvider` / `readOwner` (still used by dashboard, profile, sync, onboarding, manual entry, records list controllers)
- `lib/features/records/data/records_providers.dart` (`healthRecordRepositoryProvider`)
- `lib/features/records/data/health_record_local.dart` (`HealthRecordLocal`)
- `lib/features/records/records_catalog.dart` (`ManualMetrics`)
- `lib/core/utils/jalali_dates.dart` (`JalaliDates`) — shared date utility, protected
- `lib/core/utils/persian_numbers.dart` — shared Persian-digit helper, protected
- No database table, column, migration, or repository/DAO method was deleted or
  changed. The backend API contract is frozen and untouched.

---

## Step 2: Deletions performed (small steps, with `flutter analyze` after each group)

1. **Replaced Report screen body (placeholder).** `reports_tab.dart` keeps the
   `ReportsTab` class name and the `/reports` route. Body is now a themed
   `AppScaffold` showing only the existing localized `reportsTitle` in a centered
   `Text` (`AppTypeScale.body`, `context.tokens.text`, `TextAlign.center`).
   RTL-safe, theme tokens only, no new strings, no new packages. Navigation and
   bottom nav keep working.
2. **Deleted widgets:** `weekly_report_screen.dart` → `flutter analyze` clean
   (only test-file errors, expected).
3. **Deleted providers/loader:** `weekly_report_loader.dart` → analyze clean.
4. **Deleted models/calculation:** `weekly_report.dart` → analyze clean.
5. **Deleted tests:** the 3 report test files → analyze back to baseline
   (1 pre-existing unrelated info issue in `lib/app/compact_icon_nav_bar.dart`,
   which is a new uncommitted file unrelated to this task).
6. Removed only imports/code made unused by the deletions
   (`weekly_report_screen.dart` import from `reports_tab.dart`). No unrelated
   code reformatted.
7. No generated `*.g.dart`/`*.freezed.dart` existed for the deleted sources, and
   rules.md rule 10 bans code generation, so `build_runner` was not run.
8. No l10n keys deleted (see table above).

---

## What was kept and why

- `ReportsTab` class + `/reports` route + tab position 4 in `AppShell.destinations`
  and `CompactIconNavBar`: the Report tab, its route and bottom-nav position must
  stay and not crash.
- `lib/app/router.dart`: unchanged except it still references the kept
  `reports_tab.dart`; no import removed (the import target still exists).
- `lib/app/app_shell.dart`: unchanged (tab destinations, `labelFor` with
  `navReports`).
- All l10n keys (incl. `navReports`, `reportsTitle`, shared `metric*` keys).
- All shared DAO/repository methods, database schema, migrations, range logic,
  Jalali/Persian-digit utilities.
- All other features: Home, History, Profile, AI seam, devices, steps and sleep.

---

## Now-unused shared methods (listed, not deleted)

The deleted `weekly_report_loader.dart` called shared members that remain in use
elsewhere, so they are now partially less exercised but were NOT deleted:
- `HealthRecordRepository.list(ownerKey, filter, limit, offset)` — still used by
  `features/home/dashboard_controller.dart`.
- `recordsOwnerStoreProvider` / `RecordsOwnerStore.readOwner()` — still used by
  dashboard, profile, sync, onboarding, manual-entry and records-list controllers.
- `RecordsFilter` — still used by `features/home/dashboard_controller.dart`.
- `ManualMetrics` / `records_catalog.dart` — still used by records screens.
- `JalaliDates` — still used by other screens (shared date utility, protected).

No DAO/repository method, table, column or migration was removed.
---

## Tests

Deleted report-only tests (17): all tests in `reports_tab_test.dart`,
`weekly_report_loader_test.dart`, `weekly_report_test.dart`.

Added: `test/reports_placeholder_test.dart` — 2 widget tests:
- "reports placeholder renders the localized report title without errors"
- "bottom navigation switches to the Report tab and back without exceptions"

### Test results (`flutter test`)

**Before:** 345 tests, all passed.
**After:** 330 tests, all passed (345 − 17 deleted report tests + 2 added).

No failures. The only test output warnings are pre-existing (a non-fatal
`tap()` hit-test warning in `records_screens_test.dart`, unrelated to this task).

Existing tests for Home, History, Profile, devices, AI seam, nav bar and the
database all keep passing with the same pass count apart from the deleted
Report-only tests.

---

## Manual check

- Open the app, tap the Report tab → placeholder shows the localized title, no crash.
- Switch between all 5 tabs (Home, Insights, AI, Profile, Report) → no exceptions, no red error screens.
- Home gauges, History and Profile work as before.

(Verified via the widget test + analyzer + debug build; the app builds successfully.)

---

## Gates (all run inside `mobile/`)

| Gate | Command | Result |
|------|---------|--------|
| Analyze | `flutter analyze` | 1 issue found — pre-existing `info` in `lib/app/compact_icon_nav_bar.dart` (`prefer_const_constructors`), a new uncommitted file unrelated to this task. No new issues in changed files. |
| Format | `dart format --set-exit-if-changed` on changed files | Clean (0 changed) |
| Test | `flutter test` | 330 tests, all passed |
| Build APK | `flutter build apk --debug` | Succeeded (`build\app\outputs\flutter-apk\app-debug.apk`) |

---

## Commit

Staged and committed **only** the files this task changes:

- `mobile/lib/features/reports/presentation/reports_tab.dart` (modified — placeholder body)
- `mobile/lib/features/reports/data/weekly_report_loader.dart` (deleted)
- `mobile/lib/features/reports/domain/weekly_report.dart` (deleted)
- `mobile/lib/features/reports/presentation/weekly_report_screen.dart` (deleted)
- `mobile/test/reports/reports_tab_test.dart` (deleted)
- `mobile/test/reports/weekly_report_loader_test.dart` (deleted)
- `mobile/test/reports/weekly_report_test.dart` (deleted)
- `mobile/test/reports_placeholder_test.dart` (added)

Pre-existing uncommitted edits in other files (app_shell, l10n gen, pubspec,
auth/home/insights/profile/design_system, android/ios, etc.) were intentionally
left unstaged and uncommitted.

Commit message: `Remove old Report code, keep Report tab placeholder`