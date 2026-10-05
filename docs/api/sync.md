# Synchronization API — `/api/v1/sync` (Tasks A3 + A7)

The mobile app is **local-first**: the phone owns the full raw history; the
server receives only what an explicit operation requires (ADR-0003).
Overview/errors: `docs/api/mobile-contract.md`. Schemas:
`backend/app/schemas/sync.py`. Design details:
`docs/engineering/synchronization.md`.

**Status:** all three operations are implemented (Task A7); shapes were frozen
in Task A3. One additive field: `SyncUploadResponse.failed` (server-side
storage failures, distinct from validation rejections). Errors are now only
`401`/`422` — no endpoint here returns `501` anymore.

## What stays local vs what crosses the wire

| Data                          | Stays local (device) | Sent to backend | Why it is sent | What the backend stores |
| ----------------------------- | -------------------- | --------------- | -------------- | ----------------------- |
| Complete raw measurement history | yes (source of truth) | never in bulk   | privacy + storage; server must not be a full mirror | nothing |
| Selected records (user-chosen backup / features) | copy kept locally | `POST /sync/upload` (explicit batch) | cross-device access, readiness/AI/report computation | `health_records` rows for that user |
| Per-source upload watermark   | yes (displayed via status) | reported as `next_cursor` | server tracks its own watermark | `sync_states.cursor` |
| Download cursor (what changed) | yes — stored client-side | echo as `since` | resumes the incremental pull across sessions | nothing (stateless query) |
| Batch bookkeeping             | acknowledgment copy   | —               | idempotent retries | `sync_batches` (result per `client_id`) |
| Account, profile, devices     | session copy         | auth/profile/device endpoints | identity and device registry | `users`, `user_profiles`, `devices` |
| Derived results (readiness, reports, AI chat) | cache optional      | read-only via analytics/reports/ai endpoints | expensive to compute on device | `readiness_results`, `reports`, `conversations` |

Rules for the apps:

1. Never auto-upload the whole local database. Upload is a deliberate batch
   (default: only records newer than the last successful upload, capped at
   `max_batch_size`).
2. Everything needed for daily use (charts, logging, history) must work with
   **no network** against the local store.
3. The server is allowed to keep only what the operations in
   `docs/api/mobile-contract.md` define.
4. There are **two cursors with two jobs** (see §Cursors): upload returns an
   acknowledgment watermark, `/sync/changes` returns the download watermark.
   Passing one to the other is a `422`.

## GET `/api/v1/sync/status` — 200

Call before deciding what to move. Response (`SyncStatusResponse`):

```json
{
  "server_time": "2026-10-03T10:30:00Z",
  "max_batch_size": 500,
  "sources": [
    {"source_key": "manual", "cursor": "2026-10-03T10:30:00+00:00",
     "last_sync_at": "2026-10-03T10:30:00+00:00"}
  ]
}
```

- `server_time` — for clock-skew detection; warn if device skew > 5 min.
- `sources[]` — one entry per source **this user** has uploaded to (empty
  before the first upload). `cursor` is that source's upload watermark
  (`next_cursor` of the last processed batch); `last_sync_at` is when the
  watermark was last written.
- Errors: `401` only (nothing to validate).

## §Cursors — two watermarks, never mixed

| Cursor | Produced by | Consumed by | Stored | Meaning |
| ------ | ----------- | ----------- | ------ | ------- |
| upload watermark | `POST /sync/upload` → `next_cursor`, shown by `GET /sync/status` | nobody (display/telemetry only) | `sync_states` per (user, source) | "the server has processed my uploads through this instant" |
| download watermark | `GET /sync/changes` → `next_cursor` | `GET /sync/changes?since=` | client-side | "I have applied every change up to this `(updated_at, id)`" |

Both are opaque strings — never parsed or constructed by the client. The
server recognizes its own formats, so an upload watermark sent as `since`
(and vice versa) is a `422 validation_error`, never a silent mis-read:
using the wrong axis could skip cross-device records that were uploaded
*before* this device's last upload — a skip the contract forbids (ADR-0005).

## POST `/api/v1/sync/upload` — 200

Explicit batch upload of chosen records.

Request (`SyncUploadRequest`):

```json
{
  "source_key": "manual",
  "client_id": "batch-2026-10-03-001",
  "device_id": 3,
  "sent_at": "2026-10-03T10:30:00Z",
  "records": [
    {
      "client_record_id": "f1e2d3c4-b5a6-4978-9012-3456789abcde",
      "metric_type": "glucose",
      "measured_at": "2026-10-03T10:30:00Z",
      "value_num": 95.0,
      "value_num_secondary": null,
      "value_text": null,
      "unit": "mg/dL",
      "source_record_id": "vendor-991",
      "extra": null
    }
  ]
}
```

### Idempotency — three layers, in this order

1. **`client_id` (1–64 chars) — the whole batch.** Once a batch answers `200`,
   re-sending the same `client_id` replays the stored result byte-for-byte
   (fresh `server_time` only): no records are reprocessed, no rows added. A
   batch that failed with `401`/`422` stores nothing, so the corrected request
   may reuse the same `client_id`. When the *content* changes (e.g. after
   fixing rejected records), start a **new** `client_id`.
2. **`client_record_id` (1–64 chars, use a UUID) — one record.** Stored at
   most once per user (unique index). Same id + same measurement content →
   counted in `duplicates`; same id + different content → `rejected` with
   code `duplicate` (conflicting data is never silently dropped).
3. **Dedup tuple** `(metric_type, measured_at, source_key,
   source_record_id)` — catches equal measurements that arrive under new
   client ids (the A6 rule, values deliberately excluded).

### Per-record outcomes — nothing is ever discarded silently

| Outcome | Field | Meaning | Client action |
| ------- | ----- | ------- | ------------- |
| accepted | `accepted` (count) | stored now | mark as synced |
| duplicated | `duplicates` (count) | already stored (any layer above) | mark as synced |
| rejected | `rejected[]` | understood but invalid — not stored | fix locally, resend in a **new** batch |
| failed | `failed[]` | server-side error — not stored | retry unchanged (`retryable: true`) |

`rejected[].code` values (fix locally; do not resend unchanged):

- `invalid_metric` — blank/whitespace-only `metric_type`.
- `invalid_value` — no usable value slot, or a non-finite number (NaN/±inf).
- `unknown_source` — `source_key` blank or not registered on this server
  (registered: `manual`, `apple_health`, `google_fit`); the whole batch is
  rejected this way and `next_cursor` stays `null`.
- `duplicate` — `client_record_id` already stored with different data.
- `out_of_order` — reserved for future strictly-ordered sources; **not
  emitted in P1**.

`failed[].code`: `storage_error` (`retryable: true`). Structural problems
(missing fields, empty/oversized batch, JSON booleans as numbers, unknown or
foreign `device_id`) never reach per-record outcomes — they are `422` for the
whole request.

Limits: `records` length 1–`max_batch_size` (500). `device_id`, when sent,
must be the caller's device — otherwise `422` and **nothing** is written.

Response 200 (`SyncUploadResponse`):

```json
{
  "client_id": "batch-2026-10-03-001",
  "accepted": 12,
  "duplicates": 3,
  "rejected": [
    {"client_record_id": "f1e2d3c4-...", "code": "invalid_value",
     "message": "value_num must be positive."}
  ],
  "failed": [
    {"client_record_id": "a1b2c3d4-...", "code": "storage_error",
     "message": "The record could not be stored; resending it unchanged may succeed.",
     "retryable": true}
  ],
  "next_cursor": "2026-10-03T10:30:00Z",
  "server_time": "2026-10-03T10:30:00Z"
}
```

- `next_cursor` (upload watermark) is set only when something was actually
  stored or already present (`accepted + duplicates > 0`); persist it after
  the response is handled — `GET /sync/status` reports it per source.
- Errors: `401`, `422` (malformed batch, bounds, device ownership), never
  `501`. Interruptions (crash, dropped connection) may return `500` — simply
  retry the same batch: the stored prefix deduplicates.

## GET `/api/v1/sync/changes` — 200

Incremental download of server-side changes (records uploaded from other
devices, or anything stored after the caller's last pull — including rows
created through `POST /health/records`).

Query parameters:

| param    | type | constraints           | meaning                                |
| -------- | ---- | --------------------- | -------------------------------------- |
| `since`  | str  | max 255, optional     | download cursor from a previous response; omit/empty on first run |
| `limit`  | int  | 1–500, default 200    | max changes per page                   |

Response (`SyncChangesResponse`):

```json
{
  "changes": [
    {"op": "upsert", "record_id": 10, "changed_at": "2026-10-03T10:30:00Z",
     "record": {"id": 10, "user_id": 7, "metric_type": "blood_pressure",
                "value_num": 120.0, "value_num_secondary": 80.0,
                "value_text": null, "unit": "mmHg",
                "measured_at": "2026-10-03T10:30:00Z", "source_id": 1,
                "device_id": 3, "source_record_id": null, "extra": null,
                "created_at": "2026-10-03T10:30:00Z",
                "updated_at": "2026-10-03T10:30:00Z"}}
  ],
  "next_cursor": "2026-10-03T11:00:00Z",
  "has_more": true,
  "server_time": "2026-10-03T11:00:00Z"
}
```

- The watermark is `(updated_at, id)` — ties inside one timestamp can never
  skip a row, and re-delivery is harmless because every change is an upsert.
- `op = "delete"` exists in the contract for later tasks; **P1 only emits
  `upsert`** (no delete operation exists yet), so `record` is always present.
- Loop: request → apply → store `next_cursor` → repeat while
  `has_more == true`. When there is nothing new, `changes` is empty and
  `next_cursor` echoes your own cursor (it never advances past rows that
  were not returned).
- Cursors are opaque strings — never parsed or constructed by the client.
- **`since` accepts only download cursors.** Anything else — garbage, or an
  upload `next_cursor` — is `422 validation_error`; the server never guesses.
- Errors: `401`, `422` (malformed / wrong-axis cursor), never `501`.

## Recommended sync algorithm (apps)

1. `GET /sync/status` → compare upload watermarks, detect clock skew.
2. **Upload:** build a batch from local records not yet acknowledged
   (≤ `max_batch_size`, fresh `client_id` per batch), `POST /sync/upload`,
   persist `next_cursor`, then mark the batch acknowledged locally — only
   after the response arrives. On `500`/timeout, resend the same batch: the
   stored prefix deduplicates and a replayed `client_id` is free.
3. **Download:** `GET /sync/changes?since=<cursor>` loop using the cursor
   from the *changes* responses (never the upload watermark), apply upserts
   transactionally, persist each `next_cursor`.
4. Run on app foreground, after a successful manual entry, and on a periodic
   worker — never continuously.
5. On `401`: refresh once (see `docs/api/auth.md`), then abort and retry later.
   Partial failures must leave local state unchanged (apply steps are atomic).
6. When the upload answers `rejected`/`failed` entries: fix the rejected
   records locally and resend them in a **new** batch; resend failed entries
   unchanged in the next batch.
