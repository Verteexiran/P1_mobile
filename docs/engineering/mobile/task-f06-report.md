# F06 report — Device registry UI (screen, route, controller, widget tests)

Tested the device registry over the frozen v1 sync API: `GET /devices`,
`GET /devices/sources`, `GET /devices/{id}/status`, `POST /devices`, nested
under the Home shell at `/home/devices`, Farsi-only UI via Riverpod
controller, design-system tokens, plus a `FakeAdapter`-based widget test.

## Files created

- `mobile/test/devices_screen_test.dart` — 6 widget tests (listed under Test
  results): list+status+empty/form cards, retry re-fetches, exact POST body,
  409 conflict → calm Farsi note, empty-name client-side rejection. Same seam
  as `ai_screens_test.dart` (scripted `FakeAdapter`, Farsi/RTL shell).
- `mobile/docs/engineering/mobile/task-f06-report.md` — this file.

## Files changed

### Network DTOs
- `mobile/lib/core/network/sync_dtos.dart` — `DeviceListResponse` (`items` +
  `has_more` page). `DeviceRead` and `DeviceRegistrationRequest` already
  existed (`toJson()` contains no `user_id`).

### Devices feature (`mobile/lib/core/features/devices/`)
- `devices_repository.dart` — `listDevices()`, `getStatusFor(id)`,
  `registerDevice(...)` over `ApiClient`. Bearer identity only, no `user_id`;
  409 → `null`, 422 → `ValidationFailure`, 404 → `NotFoundFailure`.
- `devices_controller.dart` — `DevicesController` (`Notifier<DevicesState>`):
  refresh loads devices+sources+status rows, `register()` validates empty
  name client-side, 409 → `devicesRegisterConflict` note; removed unused
  `api_client.dart` import.

### App shell
- `mobile/lib/app/constants.dart` — `AppRoutes.devices` (`/home/devices`).
- `mobile/lib/app/router.dart` — nested devices route under the Home shell.

### UI
- `mobile/lib/features/home/devices_screen.dart` — full registry screen:
  loading `CircularProgressIndicator`, error → `FriendlyError`+retry,
  empty → `EmptyState`+register form, rows → `_DeviceCard` (name/source/
  `StatusPill` tone + icon), `_SourcesCard`, `_RegisterCard` (name +
  source dropdown + register button), all Farsi via `context.tokens` tokens,
  RTL-safe directional padding.
- `mobile/lib/features/home/home_screen.dart` — entry button wired to
  `/home/devices`.

### Localization
- `mobile/lib/l10n/app_fa.arb` — ~13 new keys (`devicesTitle/Empty*/Register*/SourcesTitle/Retry`, `syncDeviceStatus*`, `syncNeverSynced`, `devicesNameRequired`, `devicesRegisterConflict`).
- `mobile/lib/l10n/gen/app_localizations.dart`,
  `mobile/lib/l10n/gen/app_localizations_fa.dart` — regenerated via
  `flutter gen-l10n`.

## Packages added

None (rule 10). Uses `dio`, `flutter_riverpod`, `flutter_test` only.

## Commands run (all inside `mobile/`)

- `dart format test/devices_screen_test.dart` — PASS (0 changed).
- `flutter analyze test/devices_screen_test.dart` — `No issues found!`
- `flutter test test/devices_screen_test.dart` — **All 6 tests passed.**
- `flutter analyze` (whole project) — `No issues found!` (ran in 3.6 s).
- `flutter test` (whole suite) — **293 pass, 2 fail**:

  1. `app_test.dart` "every tab shows a localized placeholder screen" —
     `pumpAndSettle` hangs on tab 2 (AI `_Loading` spinner); attributed to
     sync-engine lifecycle, not F06.
  2. `records_local_test.dart` "schema (v1) creates the records table and the
     three owner indexes" — `HEAD` already creates a fourth index
     (`idx_records_owner_server`, added in F09) while the test expects three.

  Both verified pre-existing on `HEAD` via a git worktree baseline run
  (`../Test-P1-headcheck`, since removed). Identical failures appear in the
  gauge-redesign and P1 reports.

## Test results

**New widget tests** (`devices_screen_test.dart`) — all pass:
- list shows device name, Farsi status word, sources list (`دستی`), register
  form; machine status codes never leak into UI.
- empty registry keeps `EmptyState` + register form + `AppButton`.
- 500 → `FriendlyError` Farsi title + retry; retry re-fetches (2 GET calls);
  backend English (`internal_error`) never shown.
- register posts exact `DeviceRegistrationRequest` body (`name`,
  `sourceKey`, `externalId`), no `user_id`; new row appears with
  `syncNeverSynced`.
- 409 → `devicesRegisterConflict` Farsi note, empty list still shown.
- empty name → `devicesNameRequired` client-side, no POST sent.

**Pre-existing failures** — `app_test.dart` tab-2 hang and `records_local_test.dart`
fourth-index expectation; both on `HEAD`, unrelated to F06.

## Problems / warnings

- `devicesRegisterTitle` and `devicesRegisterAction` share one Farsi string
  (card title + button) → `findsWidgets` used instead of `findsOneWidget` in
  two tests.
- Test view resized to `800x1400` in `pumpDevices` so the register button
  (bottom of stacked cards) stays on-screen under `t.pumpAndSettle()`.
- Whole-tree `flutter test` keeps the 2 pre-existing failures; F06 adds none.
- Full-suite pass count dropped vs. the 206/276 figures in older reports
  because newer tasks (router redirect, AI chat, requests) added more tests.

## Decisions

1. **Repository stays one layer:** `DevicesRepository` owns `ApiClient` +
   `DeviceStore`; screen → controller → repository → client (rule layering).
2. **Bearer identity only:** registration body omits `user_id` per frozen
   contract; `DeviceRegistrationRequest.toJson()` asserted in tests.
3. **409 is calm, not an error:** returns `null`, surfaces as the Farsi
   `devicesRegisterConflict` form note; list unchanged.
4. **Empty-name rejection is client-side:** no network call, Farsi note inline
   in the field (`AppTextField.errorText`).
5. **Widget tests mirror `ai_screens_test.dart`:** `FakeAdapter` on exact
   `options.path` strings (`'/devices?limit=100&offset=0'` inline query),
   `scriptedClient(adapter:, tokens:)` helper, Farsi assertions only.
6. **`context.tokens` tokens, never `AppColors`; `EdgeInsetsDirectional` for
   RTL alignment.**

## Scope

F06 only: repository endpoints, controller, registry screen, route, entry
button, Farsi strings, widget tests, this report. No backend changes, no
local `device_id` persistence beyond `device_store` (already present), next
task not started. Stopping here.

## Git

- Commit: `F06: device registry UI` — repository endpoints, controller,
  screen, route, entry button, localization, widget tests, and this report.
- Build output (`mobile/build/`, `.dart_tool/`, `local.properties`) stays
  git-ignored.