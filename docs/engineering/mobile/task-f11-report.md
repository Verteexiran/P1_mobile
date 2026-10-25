# F11: Fix duplicate history rows after sync (client_record_id re-link)

## Problem
After a locally-saved health record is synced to the backend, `/sync/changes`
returns the same record (echoing the locally-generated `client_record_id`).
`applyServerRecord` could not re-link the server row to the existing local row
because it never tried matching on the server-returned `client_record_id`. It
fell through to INSERT, creating a second row with `client_record_id =
'server-N'`. The history list then showed the same measurement twice — once
with the original local client id (pending → synced), once with `server-N`
(synced).

## Root cause
`applyServerRecord` matched in this order:
1. `server_record_id` — fails because `markSynced()` only sets `sync_state =
   'synced'`, never writes `server_record_id` back to the local row
2. `client_record_id = 'server-N'` — fails because the local row has a
   different locally-generated id
3. dedup tuple (metric, measured_at, source_key, source_record_id) — may fail
   if `measured_at_utc` precision differs (local ms vs server seconds)
4. INSERT — duplicate row created

The server echoes back the original `client_record_id` in the `/sync/changes`
record map, but the code never looked at it.

## Changes

### `mobile/lib/features/records/data/health_record_repository.dart`
- Added `String? clientRecordId` parameter to `applyServerRecord`
- Added a new match step (after `server-<id>` fallback, before dedup tuple):
  `WHERE owner_key = ? AND client_record_id = ?` using the server-returned id.
  On match, UPDATE the existing row in place and return `matchedOurs`.
- Updated doc comment to document the new match order.

### `mobile/lib/core/features/sync/sync_engine.dart`
- `_downloadAll` now extracts `change.record['client_record_id']` and passes it
  to `applyServerRecord` as `clientRecordId`.

### `mobile/lib/core/database/local_database.dart`
- Bumped `dbVersion` from 4 to 5.
- Added `oldVersion < 5` one-time migration that collapses exact-content
  duplicate rows created by the bug before the fix. For each group sharing
  the same content fields (`owner_key`, `metric_type`, `value_num`,
  `value_num_secondary`, `value_text`, `unit`, `measured_at_utc`, `source_key`,
  `source_record_id`), keeps the row linked to a server id if any
  (highest `id` as tiebreak), otherwise keeps the newest row (highest `id`).
  Deletes the rest. Rows differing in any content field are never deleted.
  Uses SQLite window functions (`ROW_NUMBER() OVER PARTITION BY ...`).

### `mobile/test/records_local_test.dart`
Added 6 new tests:
- `applyServerRecord client_record_id re-link (F11)`: server-returned id matches
  existing row → updates in place, returns `matchedOurs`, no duplicate
- `applyServerRecord client_record_id re-link (F11)`: missing id → falls back to
  dedup tuple (no regression)
- `applyServerRecord client_record_id re-link (F11)`: no local match → inserts new row
- `v5 migration: collapse duplicate rows (F11)`: removes exact-content
  duplicates, keeps row with `server_record_id`
- `v5 migration: collapse duplicate rows (F11)`: never deletes rows that
  differ in any content field
- `v5 migration: collapse duplicate rows (F11)`: no-op when there are no duplicates

### `docs/engineering/mobile/task-f11-report.md`
This report.

## Packages added
None.

## Commands run
- `flutter analyze` — no issues (1 pre-existing info in unrelated file)
- `flutter test` — 346 passed, 5 failed (all pre-existing `app_test.dart`
  Farsi UI failures, unrelated to this change)
- `dart format --set-exit-if-changed` — formatted 2 files, no remaining diffs

## Test results
All record tests pass (27/27 in `records_local_test.dart`, including 6 new).
Full suite: 346 passed, 5 pre-existing failures in `app_test.dart` (Farsi UI,
unrelated).

## Decisions
- Match order: `server_record_id` → `server-<id>` fallback → server-returned
  `client_record_id` (new) → dedup tuple → INSERT. The new step is placed
  before the dedup tuple because `client_record_id` is an exact identity
  match, while the tuple is heuristic.
- Migration keeps the row with `server_record_id` over the local-only row,
  because the server-linked row is the canonical version after sync.
- Migration is one-time (version 4 → 5 only); no ongoing deduplication logic
  is needed since the fix prevents new duplicates from being created.

## Warnings
None. The 5 `app_test.dart` failures are pre-existing Farsi UI test issues
unrelated to this change.