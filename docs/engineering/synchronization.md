# Synchronization Design — Test-P1 Backend (Task A7)

How the backend supports synchronization **without becoming the only
health-data source**: explicit, retry-safe batches with layered idempotency,
structured outcomes, and two opaque cursors — nothing more. The local-first
boundary is normative in ADR-0003 and `docs/api/sync.md`; cursor rules are
normative in ADR-0005.

## Scope of P1 (and deliberate non-goals)

In scope: sync status, per-source upload watermarks, batch upload with
partial-failure handling, batch metadata/replay, incremental change download.

**Not** invented for P1: no push notifications, no websockets, no background
jobs, no multi-master conflict resolution (the dedup keys make writes
converge instead), no compression/delta encoding, no end-to-end encryption
layer, no rate limiting on sync (the A4 limiter covers `/auth` only). Each of
these may arrive later only as an explicit, documented operation (ADR-0003).

## Where it sits

Same layering as Task A6: thin handlers (`app/api/sync.py`) → `SyncService`
(`app/services/sync_service.py`) → repositories → SQLite. Identity comes
exclusively from the bearer token (ADR-0002); the frozen `SyncUploadRequest`
carries **no** owner field, and extra client keys (even a spoofed `user_id`)
are ignored — the token always wins.

## Persistence

```text
health_records (+ client_record_id, unique (user_id, client_record_id))
 ├─ health_provenance            A6 ingestion audit, unchanged
sync_states (user FK, source FK, cursor; unique user+source)
                                  upload watermark per (user, source)
sync_batches (user FK, source FK nullable, client_id; unique user+client_id,
  record_count, accepted, duplicates, rejected JSON, failed JSON, next_cursor)
                                  stored result per processed batch
```

Migration: `72ffbe210b19` (A7). Tests create tables via `create_all`; the
migration is verified by `alembic upgrade head` + the head assertion in
`tests/test_domain_a2_part1.py`.

## Idempotency: three layers

| Layer | Mechanism | Catches |
| ----- | --------- | ------- |
| 1. batch `client_id` | `sync_batches` unique (user, client_id); a stored result is replayed verbatim (fresh `server_time` only) | the exact same request re-sent after any `200` |
| 2. `client_record_id` | unique index `(user_id, client_record_id)` + content comparison | the same client row arriving in a later batch |
| 3. dedup tuple | A6 `find_duplicate` + `uq_health_records_dedup` + `IntegrityError` fallback | equal measurements sent with *new* client ids |

Layer 2 distinguishes same-content (counted `duplicates`, safe) from
different-content (rejected `duplicate`): conflicts are reported, never
silently overwritten. A batch that fails with `401`/`422` writes no batch row,
so the corrected request may reuse the `client_id` — retries are never
blocked by a tombstone.

## Batch processing (per record)

```text
resolve source (registered only; else every record -> rejected unknown_source)
validate device_id once (foreign/unknown -> 422, nothing written)
for each record:
  semantic check      -> invalid_metric / invalid_value  (rejected)
  client_record_id?   -> same content: duplicated | different: rejected duplicate
  create_record(...)  -> tuple dedup + IntegrityError race fallback (A6)
  SQL failure         -> rollback this record only -> failed (storage_error)
                        unexpected error           -> propagate (500)
after the loop: watermark (if anything stored) + batch row, one commit
```

Outcomes are always all four counts/lists — `accepted`, `duplicates`,
`rejected[]`, `failed[]` — so no record is ever dropped without a trace.

## Transaction and interruption model

- **Each accepted record commits on its own** (same as A6 `create_record`),
  so a crash leaves a *durable prefix*, never a half-written row.
- **Batch metadata commits last.** If the request dies before it, there is no
  replay record: the retry reprocesses the batch, the prefix deduplicates via
  layers 2–3, and the tail is stored — the system converges to exactly one
  row per measurement.
- If the response is lost *after* the metadata commit, the retry hits layer 1
  and replays the stored result.
- A recoverable SQL error on one record rolls back only that record and
  reports `failed` (`retryable: true`); the rest of the batch proceeds. Only
  unexpected errors abort the request (HTTP `500` envelope) — and then the
  durable-prefix property makes the retry safe.

## Two cursors, two axes

| | Upload watermark | Download cursor |
| - | --------------- | --------------- |
| value | server processing instant (ISO 8601) | `(updated_at, id)` of the last applied change |
| storage | `sync_states` per (user, source) | client-side only; echoed by the server |
| surfaced by | upload `next_cursor`, `GET /sync/status` | `GET /sync/changes` responses |

Why not one cursor: with several devices, a watermark taken at *this* device's
upload time is **ahead** of records other devices uploaded earlier but this
device has not downloaded yet — feeding it to `/sync/changes` would skip them
forever, violating ADR-0005 ("never skips or repeats"). The download cursor is
therefore only ever minted by `/sync/changes`; the server recognizes its
`timestamp|id` format and answers `422` for anything else — including an
upload watermark — instead of guessing. Changes are upserts keyed by
`record_id`, so a *repeated* delivery is harmless; only a skip could corrupt
state, and skips are engineered out: strict ordering on `(updated_at, id)`,
never advancing the cursor past rows that were not returned, echo-on-empty.

## Security

- **Ownership**: every query filters by the token's `user_id` first; batch
  replay is scoped `(user_id, client_id)`; status/changes/upload never read or
  write across accounts; `device_id` is ownership-checked before any write.
- **No client-controlled identity**: no payload field selects an owner
  (extra keys are ignored, not honored).
- **Logs**: sync logs are `debug`-level and carry counts only — no values,
  no record payloads, no tokens; unhandled errors log the request id and a
  traceback, never record contents. Error messages are generic ("Unknown
  device_id.") so responses cannot probe other accounts.

## Extending the interface

- **New sources**: add a `(key, display_name)` entry to
  `HealthSourceRepository.KNOWN_SOURCES` + a seed migration. Sync accepts
  only registered keys — vocabulary grows server-side, never from client
  input.
- **Deletes**: `SyncChangeItem.op` already reserves `"delete"`; a future
  delete endpoint must emit it and update the boundary table (ADR-0003).
- **`out_of_order`**: reserved for strictly ordered per-source streams.
- **New `failed` codes**: widen the `Literal` additively (v1 policy).
- **Real cloud-sync strategies** (push, E2E, compression): add explicit
  operations and update `docs/api/sync.md` — never silently.

## Test coverage map (`backend/tests/test_sync_a7.py`)

| Required scenario | Tests |
| ----------------- | ----- |
| first sync | `test_first_sync_stores_records_batches_and_metadata`, status watermark tests |
| repeated sync | `test_repeated_sync_counts_tuple_duplicates`, `test_repeated_client_record_ids_are_duplicates_not_new_rows` |
| duplicate request | `test_duplicate_batch_request_replays_the_stored_result` |
| partial batch failure | `test_partial_batch_failure_reports_every_outcome`, `test_client_record_id_reused_with_different_data_is_rejected` |
| malformed record | `test_missing_required_field_is_422_with_field_details`, `test_empty_and_oversized_batches_are_422`, `test_boolean_value_is_rejected_at_the_schema_level`, `test_unknown_source_rejects_every_record` |
| unauthorized sync | auth-boundary trio + `test_cross_user_sync_is_fully_isolated` |
| retry | `test_retry_after_a_failed_request_succeeds_with_the_same_client_id`, `test_server_side_failure_counts_as_failed_and_stays_retryable` |
| interruption recovery | `test_interrupted_upload_recovers_on_retry` |
| cursor correctness | `test_changes_first_pull_returns_uploaded_records`, `test_changes_pagination_resume_and_cursor_echo`, `test_changes_rejects_malformed_and_foreign_axis_cursors`, `test_records_from_the_single_record_endpoint_appear_in_changes` |
| identity | `test_upload_body_identity_field_never_changes_ownership` |

All 24 tests in `backend/tests/test_sync_a7.py` pass; the full suite is 319
green.