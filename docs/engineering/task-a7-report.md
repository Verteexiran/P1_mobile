# Task A7 Report — Synchronization API (status/upload/changes, retry-safe)

Date: 2026-10-04. Environment: Windows 11, VS Code terminal (PowerShell),
Python 3.13. Read first: `docs/engineering/task-a3-report.md`,
`docs/api/sync.md` (contract + cursor rules),
`docs/engineering/synchronization.md` (new design doc),
`docs/adr/ADR-0003` + `docs/adr/ADR-0005`.

Goal: implement the three frozen `/sync` operations on top of the A6 records
path — explicit batch upload, per-source watermarks, incremental change
download — such that *any* retry (lost response, client crash mid-batch,
repeated batch, interrupted request) can never duplicate, drop, or reorder
data, and every record gets an explicit outcome. No frozen shape changed
(one additive response field: `SyncUploadResponse.failed`).

## Files created

```text
backend/app/repositories/sync_batch_repository.py
                                        get_for_client_id / create; per-user
                                        batch metadata + stored results
backend/app/services/sync_service.py    status / upload / changes, portable
                                        boundary comparison, per-record outcome
                                        classification
backend/alembic/versions/72ffbe210b19_a7_sync_batches_and_client_record_id.py
                                        sync_batches table + client_record_id
                                        column with unique (user_id,
                                        client_record_id) index
backend/tests/test_sync_a7.py           24 tests (see coverage table below)
docs/engineering/synchronization.md     sync design doc (new)
docs/engineering/task-a7-report.md      (this report)
```

## Files changed (no new runtime dependencies)

```text
backend/app/schemas/sync.py             additive: SyncFailedItem +
                                        SyncUploadResponse.failed; sync
                                        record schema rejects boolean payloads
                                        (StrictFloat, same rule as A6)
backend/app/models/health.py            HealthRecord.client_record_id +
                                        unique (user_id, client_record_id)
                                        index; new SyncBatch model
backend/app/models/__init__.py          export SyncBatch
backend/app/repositories/health_record_repository.py
                                        find_by_client_record_id
backend/app/repositories/sync_state_repository.py
                                        list_for_user + upsert writing the
                                        upload watermark (synced_at) per
                                        (user, source)
backend/app/services/health_record_service.py
                                        create_record accepts
                                        client_record_id (A6 behavior kept;
                                        dedup tuple unchanged)
backend/app/api/sync.py                 three real handlers (no more 501),
                                        thin, with SYNC_RESPONSES 401/422
backend/app/api/v1.py                   sync router declares SYNC_RESPONSES
backend/tests/test_domain_a2_part1.py   alembic head → 72ffbe210b19; expected
                                        table set + "sync_batches"
backend/tests/test_openapi_a3.py        sync operations move to IMPLEMENTED;
                                        SyncFailedItem in the schema set
backend/tests/contract_examples.py      SyncFailedItem + failed[] example
docs/api/sync.md                        rewritten for A7: status/upload/
                                        changes, three-layer idempotency,
                                        outcome table, two cursor axes,
                                        recommended client algorithm
docs/api/mobile-contract.md             19/32 live, catalog rows 21–23, 501 row
docs/api/openapi-notes.md               sync declares 401/422; 501 scope
docs/domain/overview.md                 16 tables, client_record_id, A7 decision
docs/domain/health-data.md              sync identity bullet + dedup guards
docs/engineering/development.md         five revisions incl. 72ffbe210b19
README.md                               tasks A1–A7
```

## Test coverage (`backend/tests/test_sync_a7.py`, 24 tests)

Grouped by requirement — the same map appears in
`docs/engineering/synchronization.md`:

- **Auth boundary** (4): all three endpoints reject missing/forged tokens and
  tokens of deleted accounts; cross-user isolation is asserted end to end
  (other user's records never appear in status/changes, foreign `device_id`
  is `422`).
- **Status** (2): empty first status with limits; watermark surfaces after the
  first sync.
- **First sync** (2): records + batch metadata + watermark stored; a spoofed
  body identity field never changes ownership.
- **Repeated/duplicate** (3): same batch `client_id` replays the stored
  result; tuple duplicates are counted, not re-inserted; repeated
  `client_record_id`s stay duplicates.
- **Partial failure** (6): every outcome in one batch; conflicting content for
  an existing `client_record_id` is `rejected duplicate`; unknown source
  rejects every record; malformed body/oversized batch `422`; booleans
  rejected at schema level; missing field `422` with field details.
- **Retry/interruption** (3): retry with the same `client_id` after a failed
  request succeeds; a simulated storage error is `failed` + retryable;
  interrupted upload recovers on retry with no extra rows.
- **Changes/cursors** (4): first pull, pagination/resume + cursor echo,
  malformed and foreign-axis cursors `422`, records written through the A6
  endpoint appear in `/changes`.

## Design decisions worth recording

1. **Three idempotency layers, not one.** `client_id` replay (stored batch
   result), `client_record_id` unique per user, and the A6 tuple dedup cover
   different failure points (lost response, later batch, changed client ids).
   Using only the newest layer would leave older retries unprotected.
2. **Batch metadata commits last.** Handlers therefore need no distributed
   transaction: a crash before metadata leaves a durable prefix that the
   retry reclassifies as duplicates, while a crash after metadata replays the
   stored result. No tombstone can block a legitimate retry (`401`/`422`
   write nothing).
3. **Conflicting `client_record_id` is a rejection, never an overwrite.**
   Same content is `duplicates`; different content is `rejected` with a
   `duplicate` code — the client must see the conflict, so silent loss is
   impossible.
4. **Two cursors on two axes.** The upload watermark (ISO instant, in
   `sync_states`) cannot be used to pull changes without skipping other
   devices' earlier records, so `/sync/changes` mints and accepts only its own
   `(updated_at, id)` cursor and answers `422` for foreign formats.
5. **Portable boundary comparison.** SQLAlchemy row-value `tuple_()`
   comparison is not dependable across the supported SQLite versions here, so
   `_beyond` builds the equivalent `(a > x) OR (a = x AND b > y)` predicate —
   same ordering semantics, no dialect surprise.
6. **Outcomes are exhaustive by construction.** The service classifies every
   record into `accepted`/`duplicates`/`rejected`/`failed`; nothing is
   silently skipped, and counts are asserted in tests.

## Problems found and fixed

1. **Row-value comparison in SQLite.** The first `/changes` implementation
   used `tuple_(updated_at, id) > (...)`; tests showed it is not portable for
   the naive-UTC timestamps stored here. Fix: `_beyond` with an explicit OR/AND
   predicate (still a single indexed range scan on `(updated_at, id)`).
2. **NaN in the interruption test.** `httpx` refuses to serialize `NaN`, so
   the raw-body malformed case could not go through the JSON helper. Fix: send
   `json.dumps(...)` bytes with an explicit `Content-Type` in `_upload_raw`,
   which is also what a real client would do.
3. **Replay vs retry deadlock.** Storing a batch row *before* processing meant
   a failed request (e.g. `422`) left a tombstone, so a corrected retry with
   the same `client_id` would replay an error instead of doing work. Fix:
   write the batch row last, only after a processed batch, and never for
   `401`/`422`.
4. **`duplicate` vs `conflict` ambiguity.** The first version treated any
   existing `client_record_id` as duplicated, which would have swallowed a
   client bug that reused ids with new data. Fix: compare the stored content
   and reject with an explicit `duplicate` code on mismatch.
5. **Unexpected exceptions were being swallowed.** The per-record guard must
   not catch everything: catching `Exception` turned programming errors into
   `failed` records. Fix: catch only `SQLAlchemyError`/`ApiException`; anything
   else propagates (`500`), and the interruption test asserts `RuntimeError`
   surfaces while the durable prefix stays intact.
6. **Migration autogenerate gaps.** Autogenerate did not emit the composite
   unique index on `health_records(client_record_id)` in one pass and used the
   wrong column type for the JSON text columns. Fix: hand-wrote the index and
   the nullable `source_id` FK in `72ffbe210b19`, then re-ran
   `alembic upgrade head` + the head assertion in `test_domain_a2_part1.py`.
7. **Docs drift on counts.** `mobile-contract.md` still said 16/32 live and
   listed sync as `501`, and `development.md` said "four revisions". Fix:
   recounted to 19/32 (10 auth + 3 profile + 3 records + 3 sync), flipped rows
   21–23 to ✅, and documented the fifth revision.

## What is intentionally not in Task A7

- **No conflict resolution / merge policy.** The dedup keys make writes
  converge; a true edit-wins or vector-clock scheme would be a new, documented
  operation (ADR-0003), not a silent behavior of upload.
- **No push, websockets, or background jobs.** `/changes` is pull-only and
  stateless (the client owns the download cursor).
- **No delete or correction operations.** `SyncChangeItem.op` reserves
  `"delete"` for a future endpoint; v1 records stay append-only.
- **No compression, delta encoding, or E2E encryption layer** — payloads are
  plain JSON over TLS, exactly as frozen in A3.
- **No `out_of_order` emission yet.** The `failed` code exists for future
  strictly ordered streams; nothing produces it today (documented as
  reserved, not dead code to be removed).
- **No rate limiting on sync** — the A4 limiter covers `/auth` only, as in A5
  and A6. Batch size is bounded by the frozen schema instead (1–500 records).
- **No trust in client-supplied identity.** No owner field exists in the
  upload body; extra keys are ignored, so provenance always comes from the
  token.

## Remaining follow-ups

- `client_id` uniqueness is per user, so a shared/exported `client_id` across
  devices of the same user would replay another device's result — fine for v1
  (clients generate UUIDs), worth a documented convention if device identity
  ever enters the batch body.
- Batch results are stored forever; a retention/compaction job for
  `sync_batches` may be wanted once upload volume grows.
- `/sync/status` returns watermarks from `sync_states`; if a future source has
  no uploads, the watermark is `null` — clients must treat `null` as "never
  synced", already documented in `docs/api/sync.md`.
- A real cloud-sync provider (Health Connect / HealthKit background transfer)
  still needs an explicit contract decision before implementation.

## Success-condition checklist

1. Implement status/upload/changes behind the frozen A3 contract with no
   breaking shape change — done (`api/sync.py`, one additive field
   `SyncUploadResponse.failed`).
2. Retry-safe: repeated request, repeated batch, repeated records, retry after
   failure all converge to at most one row per measurement — done (three
   idempotency layers; tests in the repeated/duplicate and retry groups).
3. Partial failures reported per record, nothing dropped silently — done
   (`accepted`/`duplicates`/`rejected[]`/`failed[]`, asserted by
   `test_partial_batch_failure_reports_every_outcome`).
4. Interruption recovery: a crash or error mid-batch leaves a durable prefix
   that the retry completes without duplication — done
   (`test_interrupted_upload_recovers_on_retry`,
   `test_server_side_failure_counts_as_failed_and_stays_retryable`).
5. Per-user isolation everywhere (status, upload, changes, batch replay,
   device ownership) — done (`test_cross_user_sync_is_fully_isolated` and the
   auth-boundary group).
6. Cursors correct on both axes: no skips, no repeats, echo-on-empty, foreign
   format rejected — done (changes/cursor group; ADR-0005 rules).
7. Automated tests for every rule above — done (24 new tests; suite 319
   green).
8. Docs updated: `docs/api/sync.md` (rewritten),
   `docs/engineering/synchronization.md` (new), this report (new),
   `mobile-contract.md` (19/32), `openapi-notes.md`, `development.md`,
   `domain/overview.md`, `domain/health-data.md`, `README.md` — done.
9. Quality gate green: `pytest` 319 passed; `ruff check` clean;
   `ruff format --check` clean; `alembic current` → `72ffbe210b19 (head)` —
   done. No commit made (per instruction).
