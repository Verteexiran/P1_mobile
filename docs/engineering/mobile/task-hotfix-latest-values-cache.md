# Hotfix: Latest Values Cache Invalidation on Record Add

| | |
|---|---|
| **Version** | 1.0 |
| **Context** | Mobile (Flutter) — Home "Latest Values" stale after Add Record |
| **Status** | Implemented, regression test green, gates checked |

## Problem

Adding a record from the "Add Record" screen appeared in the "Health Records"
list but NOT in the "Latest Values" section on the Home tab until the app was
closed and reopened.

## Root cause

- "Latest Values" is `DashboardState.latestValues` owned by
  `DashboardController` (`mobile/lib/features/home/dashboard_controller.dart`,
  provider `dashboardControllerProvider`). It is loaded once via
  `Future.microtask(refresh)` → `_loadLatestValues()` (newest 100 local rows,
  first-hit per `kDashboardMetrics`) and then cached while Home stays alive.
- `ManualEntryController.save()`
  (`mobile/lib/features/records/manual_entry_controller.dart`) inserted via
  `HealthRecordRepository.create()` but never told the dashboard (or the
  records list) to rebuild. Note: the task brief's paths
  (`features/home/controllers/latest_values_controller.dart`,
  `core/repositories/health_records_repository.dart`) do not exist; the real
  files are `features/home/dashboard_controller.dart` and
  `features/records/data/health_record_repository.dart`. The
  `AnalyticsRepository` was not involved — latest values are local-only, not
  analytics.
- Why the list updated but Home did not: the list screen is pushed fresh after
  save (new `build()` → `refresh()`), while the dashboard provider instance
  under Home was already alive and stale.
- `grep ref.invalidate|ref.refresh` returned 0 hits in `mobile/lib` before the
  fix — no write path invalidated anything.

## Fix

In `ManualEntryController.save()`, on the success path only (after
`repo.create()` + `savedId` set, before `return true`):

```dart
ref.invalidate(dashboardControllerProvider);
ref.invalidate(recordsListControllerProvider);
```

- `invalidate` (not eager `notifier.refresh()`) rebuilds lazily: the next
  `ref.watch` refetches. Dashboard `build()` → `refresh()` →
  `_loadLatestValues()` reads the new local row; no extra network is forced
  when Home is not open.
- List invalidation keeps it consistent when already mounted.
- No import cycle: `dashboard_controller.dart` never imports
  `manual_entry_controller.dart`.

Files changed:
- `mobile/lib/features/records/manual_entry_controller.dart` (+2 imports,
  +2 invalidations with HOTFIX comment)
- `mobile/test/latest_values_invalidation_test.dart` (new regression test)

## Verification

- New test `saving a manual record refreshes dashboard latest values without
  restart` (in-memory ffi DB + scripted `FakeAdapter` 404ing
  readiness/summary): warms dashboard (empty) → `save()` → same container
  shows `heart_rate` in `dashboardControllerProvider.latestValues` and in
  `recordsListControllerProvider.items`. **Passed.**
- `flutter test test/latest_values_invalidation_test.dart`: **All tests
  passed.**
- `flutter test` (full): 227 pass, 2 fail — both failures pre-existing on the
  clean tree (verified via `git stash`): `app_test.dart` placeholder-tabs and
  `records_local_test.dart` schema-indexes. Unrelated to this change.
- `flutter analyze`: 11 infos, none in touched files (`manual_entry_controller`
  / `latest_values_invalidation_test` grep clean; pre-existing infos in
  `sync_dtos.dart`, `insights_trend_chart.dart`).
- Manual test (for reviewer): open Home → Add Record → save → pop → Latest
  Values shows the new value instantly, no restart.
