# F05: Local health records (offline SQLite)

| | |
|---|---|
| **Version** | 1.0 |
| **Context** | Mobile (Flutter) — local-first health records, manual entry, records list |
| **Backend** | None for this task: everything is on-device (F06 will add sync) |
| **Status** | Implemented, tests green, all gates passed |

## What was built

### Local database (`lib/core/database/local_database.dart`)

- `LocalDatabase` — a singleton over `sqflite`, file `testp1.db`, schema
  version `dbVersion = 1`.
- v1 schema `health_records`: every field of the frozen contract
  (`metric_type`, `value_num`, `value_num_secondary`, `value_text`, `unit`,
  `measured_at_utc`, `source_key`, `device_id`, `source_record_id`, `extra`)
  plus the local-only columns `owner_key` (per-user scope),
  `client_record_id` (contract idempotency key, `UNIQUE(owner_key,
  client_record_id)`), `sync_state` (`CHECK`ed to
  pending/synced/rejected). Timestamps are `INTEGER` ms-since-epoch UTC.
- Three owner-scoped indexes: `(owner_key, measured_at_utc DESC, id DESC)`,
  `(owner_key, metric_type)`, `(owner_key, source_key)`.
- Versioned, additive migrations only (`onUpgrade` never drops or renames),
  `PRAGMA foreign_keys = ON` in `onConfigure`, `deleteAll()` (logout wipe)
  and `deleteForOwner()` helpers, plus `setTestExecutor`/`resetForTest`
  seams for `sqflite_common_ffi`.

### Data layer (`lib/features/records/data/`)

- `HealthRecordLocal` — row model with `fromMap`/`toMap`; unknown map keys
  are ignored and never round-tripped (frozen-contract rule).
- `HealthRecordRepository` — hand-written SQL; **every read is scoped by
  `owner_key` first**. `create`, `getById`, `list` (metric/source/date
  filters, `limit` clamped to 1..500, offset paging, measured_at DESC/ASC,
  `total` + `hasMore`), `count`, `deleteForOwner`. `list`/`count` share one
  `_buildWhere` so filters cannot drift.
- `records_owner.dart` — `RecordsOwnerStore` (secure storage) keeps the
  opaque `owner_key`; `WHERE owner_key = ?` only, the value is never sent
  anywhere (ADR-0002, rules §4). Fallback chain: stored key →
  `user-<profile.userId>` → `local`.
- `records_providers.dart` — `localDatabaseProvider`,
  `healthRecordRepositoryProvider` (tests override these with the ffi
  executor).

### Catalog, validation, controllers

- `records_catalog.dart` — `ManualMetrics`: the six contract metrics with
  default units stored verbatim (`bpm`, `mmHg`, `mg/dL`, `kg`, `%`, `C`) and
  `needsSecondary` for blood pressure. No unit conversion, ever.
- `records_validators.dart` — technical-only validation mirroring the
  frozen request: length limits (metric 64, unit 32, text 1000), Latin +
  Persian + Arabic-Indic digit parsing via `PersianNumbers.toLatin`,
  `NaN`/`Infinity` rejected, "at least one value slot". **No medical
  judgement: `9999` or `-40` pass** (rules §7).
- `ManualEntryController` — form state (metric, per-field errors as
  codes, saving), validates then inserts through the repository; generates
  a `client_record_id` once per row (F06 will reuse it as the idempotency
  key). Widgets never touch SQL (rules §3).
- `RecordsListController` — paged list state (50/page), filters
  (metric/source/range), `refresh`/`loadMore`, error → empty-state retry.

### Screens (Farsi, RTL, dark)

- `ManualEntryScreen` — metric dropdown, value (+ systolic/diastolic for
  blood pressure), unit prefilled from the metric, Jalali date + time
  pickers, note, localized error mapping (`required`, `tooLong`,
  `invalidNumber`, `needsValue`, `saveFailed`), save → pop on success.
- `RecordsListScreen` — grouped by Jalali day (insertion order preserved
  from measured_at DESC), Persian digits, sync pill per row
  (icon + word, never color alone), pull-to-refresh, infinite scroll at
  200 px from the end, metric filter bottom sheet, Farsi empty state whose
  action navigates to `/home/records/new`.
- Routes: `AppRoutes.records = '/home/records'`,
  `AppRoutes.recordsNew = '/home/records/new'`, nested under the home
  branch → `RecordsListScreen` → `ManualEntryScreen`.
  `HomeScreen` gained the two entry points (add-first-record, view-all).

## Decisions

### Logout wipes the local database (chosen approach)

On every sign-out — manual **and** forced (`SignOutBus`, refresh failed) —
the app runs `LocalDatabase.deleteAll()` (full table wipe) and clears the
stored owner key. Rationale:

- The phone holds the **entire** health history for the current account;
  leaving it behind would let the next account on the same device read it
  unless the fallback owner key (`local`) happens to collide — a wipe
  makes that class of bug impossible instead of merely unlikely.
- `owner_key` scoping stays as the second, in-app isolation layer (it is
  what the queries rely on while signed in); the wipe is the belt to that
  suspenders.
- Order inside `signOut()`: tokens cleared → status flips to `signedOut`
  → wipe awaited. The status flip deliberately precedes the wipe so a
  stalled storage channel can never keep the user signed in; the wipe is
  awaited afterwards, so on a real device sign-out does not resolve until
  the rows are gone. Wipe failures are swallowed (a storage error must
  never block sign-out). The forced sign-out path fires the same wipe
  fire-and-forget (`unawaited`).

### `sqflite_common_ffi` for tests (and why the no-isolate factory)

- The real `sqflite` plugin needs a device/emulator; the ffi factory runs
  the **exact same** `onCreate`/`onUpgrade` SQL on the host, so the schema,
  CHECK constraint, unique key and indexes are verified without a phone.
- Inside `testWidgets` the suite uses `databaseFactoryFfiNoIsolate`:
  widget tests run under `FakeAsync`, where background-isolate query
  replies never land, `pumpAndSettle` spins on the loading spinner and the
  test hangs until killed. The no-isolate factory completes via microtasks
  and is deterministic. One helper (`test/records_test_support.dart`)
  keeps the data and widget suites on the same factory.

### Other

- No code generation (rules §10): row model, SQL and validators are
  hand-written; ARB additions went through `flutter gen-l10n`.
- `client_record_id` is generated locally once per row in the format the
  contract expects; F06's sync worker will send it as-is.

## Packages added

| Package | Where | Why (task-named) |
|---|---|---|
| `sqflite: ^2.4.4+1` | dependencies | The task requires a local-first SQLite store |
| `sqflite_common_ffi: ^2.4.3` | dev_dependencies | Run the same SQLite schema/queries in host tests without a device |

Nothing else was added (rules §10).

## Machine-local environment workaround (not in the repo)

`sqflite_android-2.4.4` ships its own
`buildscript { repositories { google(); mavenCentral() } }` block requesting
AGP `8.13.1`, and `dl.google.com` returns 404 from this network (the known
F00 issue). The first `flutter build apk --debug` died in `:sqflite_android`
project evaluation (`Could not find com.android.tools.build:gradle:8.13.1`
→ `Failed to notify project evaluation listener`). Fix:
`C:\Users\Salar_vljd\.gradle\init.d\sqflite-buildscript-mirror.gradle`
prepends the Tencent aggregate mirror (verified to serve that POM) to every
project's **buildscript** repositories — the same class of machine-local
workaround as the F00/F02 comments in `mobile/android/settings.gradle.kts`.
Project repositories are untouched (`PREFER_SETTINGS` still wins), so this
file lives outside the repository.

## Commands run and gates (inside `mobile/`)

| Gate | Output | Result |
|---|---|---|
| `dart format --set-exit-if-changed .` | `Formatted 90 files (0 changed)` | PASS |
| `flutter analyze` | `No issues found! (ran in 3.4s)` | PASS |
| `flutter test` | `00:09 +191: All tests passed!` | PASS |
| `flutter build apk --debug` | `Built build\app\outputs\flutter-apk\app-debug.apk` (108.5 s) | PASS |

## Tests (27 new; suite total 191)

`test/records_local_test.dart` — 21 tests over an in-memory ffi database:

| Group | Covers |
|---|---|
| schema (v1) | table + 3 owner indexes created, `user_version`, `sync_state` CHECK rejects unknown values |
| create + getById | full round-trip verbatim (UTC ms, unit not converted, `pending`), cross-owner `getById` → null, client id unique per owner only |
| list + paging | measured_at DESC and ASC, 120 rows paged 50/50/20 with `total`/`hasMore`, limit clamped to 1..500 |
| filters | metric, source, inclusive date range |
| isolation & wipes | two owners never see each other's rows, `deleteForOwner` is scoped, `LocalDatabase.deleteAll()` empties the table |
| validators | Latin/Persian/Arabic-Indic digits, required only when the contract demands one, NaN/Infinity rejected, **absurd-but-well-formed values pass (no clinical check)**, length limits, one-value rule, trimming, date range |

`test/records_screens_test.dart` — 6 widget tests in the real Farsi/RTL
shell (in-memory ffi DB, providers overridden):

- manual entry saves a heart rate offline as one `pending` `manual` row
  with the metric's default unit, then pops;
- empty save shows `recordsErrorRequired` and stores nothing;
- picking blood pressure reveals systolic/diastolic and saves `120/80`
  `mmHg`;
- list groups by Jalali day with localized metric labels + 2 pending pills;
- empty state shows the Farsi invite;
- filter sheet narrows the list to one metric.

## Files created

- `lib/core/database/local_database.dart`
- `lib/features/records/data/health_record_local.dart`
- `lib/features/records/data/health_record_repository.dart`
- `lib/features/records/data/records_owner.dart`
- `lib/features/records/data/records_providers.dart`
- `lib/features/records/records_catalog.dart`
- `lib/features/records/records_validators.dart`
- `lib/features/records/manual_entry_controller.dart`
- `lib/features/records/records_list_controller.dart`
- `lib/features/records/manual_entry_screen.dart`
- `lib/features/records/records_list_screen.dart`
- `test/records_test_support.dart`, `test/records_local_test.dart`,
  `test/records_screens_test.dart`
- `docs/engineering/mobile/task-f05-report.md` (this file)

## Files changed

- `pubspec.yaml` / `pubspec.lock` — the two packages above
- `lib/l10n/app_fa.arb` + regenerated `lib/l10n/gen/*` — 33 Farsi strings
  (titles, labels, errors, metric names, filter copy)
- `lib/app/constants.dart` — `records`, `recordsNew` routes
- `lib/app/router.dart` — nested records routes
- `lib/features/home/home_screen.dart` — two record entry points
- `lib/features/auth/session_controller.dart` — logout wipe (see
  Decisions)

## Problems met

1. Both screen files were assembled in chunks and ended up with interleaved
   fragments; they were deleted and rewritten in ordered chunks, then
   verified with `flutter analyze` (0 issues).
2. `SyncStateParsing.fromName` — statics on extensions must be called as
   `SyncStateParsing.fromName`, not `SyncState.fromName` (analyzer error,
   fixed).
3. `testWidgets` + isolate-based ffi DB deadlocked under `FakeAsync`
   (`pumpAndSettle` hung on the spinner; a stray `flutter_tester` then held
   `sqlite3.dll` and blocked later runs). Root cause fixed with
   `databaseFactoryFfiNoIsolate`; the stuck process was killed.
4. `signOut()` originally awaited the wipe before flipping the status; in
   the profile widget test the storage channel never completes under
   `FakeAsync`, so the status stayed `signedIn` and the F03 test failed.
   Fixed by flipping `state = signedOut` **before** awaiting the wipe
   (forced sign-out was already `unawaited`). All 191 tests green.

## Warnings / follow-ups

- The commit that closes this task also contains the still-uncommitted F04
  work (profile/onboarding); a file-level split would have produced a
  non-green intermediate F04 commit because `app_fa.arb`, `router.dart` and
  `constants.dart` carry both tasks' changes. The tree at this commit is
  fully green (all four gates).
- The Gradle init script above is machine-local and must be recreated on a
  new dev box that shares this network's mirror constraints.
- Sync upload, conflict handling and `syncState` transitions are out of
  scope (F06).


