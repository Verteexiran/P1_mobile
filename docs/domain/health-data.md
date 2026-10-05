# Health Data Domain — Canonical, Source-Agnostic Records (Tasks A6–A7)

How one `health_records` row serves every origin — Android Health Connect,
iOS HealthKit, manual entry, and future integrations — with no
platform-specific logic anywhere in the backend.

## The canonical record

One table, every metric (`metric_type` is a free string: `heart_rate`,
`blood_pressure`, `glucose`, `weight`, `spo2`, `temperature`, tomorrow's
metrics need no migration):

```text
health_records (user FK CASCADE, metric_type, value_num,
  value_num_secondary, value_text, unit, measured_at,
  source FK SET NULL, device FK SET NULL, source_record_id,
  client_record_id (A7, unique per user), extra JSON)
 └─ health_provenance (record_id FK CASCADE, event, detail)
```

- **Value** — `value_num` for single readings, plus `value_num_secondary`
  for composites (blood pressure 120/80), plus `value_text` for non-numeric
  notes. At least one slot is required; vendor leftovers go in `extra` JSON.
- **Timestamp** — `measured_at` is the *original* measurement time from the
  device/vendor (stored as naive UTC; SQLite has no tz-aware storage).
- **Provenance** — `source` (which origin), `source_record_id` (the vendor's
  id, verbatim), `device` (which registered device, if any), and the
  `health_provenance` audit row (`ingested` + detail, whose `created_at` is
  the *ingestion* timestamp). Original and ingestion times are never merged.
- **Ownership** — every row belongs to one user (`user_id` from the token,
  never the body); reads scope to the caller and foreign ids read as `404`.
- **Sync identity** — `client_record_id` (A7) is the device's own row id,
  unique per user: re-uploading a batch keeps it idempotent, and re-sending a
  client id with *different* content is reported as a rejection instead of
  silently overwriting or duplicating (`docs/engineering/synchronization.md`).

## Source-agnostic by construction

The backend knows three stable source *keys* — `manual`, `apple_health`,
`google_fit` (seeded by migration `c73afa41d209`, vocabulary in
`HealthSourceRepository.KNOWN_SOURCES`) — and deliberately nothing else:

- no `platform` column, no `if health_connect ... elif healthkit` branch, no
  vendor-named field exists in any model, schema, service, test, or doc
  beyond the key strings themselves;
- a new integration (a scale, a lab file, a future OS API) arrives as a new
  *key*, stored through the same path with the same rules — additive, no
  code change;
- unknown keys are accepted and stored under their own key (the display name
  falls back to a title-cased key), so the vocabulary grows without a
  migration.

Mapping sketch for the mobile teams (client-side only):

| Origin | `source_key` | `source_record_id` | `device_id` | `extra` |
| ------ | ------------ | ------------------ | ----------- | ------- |
| Manual entry | `manual` | omit (null) | omit or the registered device | omit |
| Health Connect | `google_fit` | the Health Connect record id | the registered device | raw fields that fit no slot |
| HealthKit | `apple_health` | the HealthKit UUID | the registered device | raw fields that fit no slot |
| Future integration | its new key | its vendor id | its device | whatever is left over |

## Data quality: technical only

The API refuses malformed records and stores everything else:

- required `metric_type`/`measured_at` and at least one value slot;
- strict finite numbers (no booleans, NaN, or infinities); trimmed text, and
  blank text counts as absent;
- `device_id` must belong to the caller;
- **no clinical judgement**: 220 bpm, 30 bpm, 250/150 mmHg are all stored
  as-is. Ranges, flags, and interpretation belong to analytics/AI/reports,
  never to ingestion.

## Deduplication: deterministic and source-aware

The dedup tuple is `(user_id, metric_type, measured_at, source_id,
source_record_id)` — enforced by unique constraint
`uq_health_records_dedup` plus a pre-insert lookup (with an `IntegrityError`
fallback for concurrent races). Consequences:

- re-posting the same vendor record returns the stored row with 200 —
  idempotent, never an error, never a second provenance row;
- **equal values never dedup**: two 72 bpm readings with different vendor
  ids are two rows; the same vendor id on another source, at another time,
  or for another user is a different tuple;
- rows without a vendor id (`source_record_id` null) collide only with each
  other through the same lookup — two manual entries at different times stay
  distinct, as do two at the same time from different sources;
- Task A7 adds two independent guards on top: a unique
  `(user_id, client_record_id)` index and stored batch results keyed by
  `(user_id, client_id)`, so a retried sync request can never multiply rows
  even when its client ids change.

## Reads: filtered, paginated, bounded

`GET /health/records` filters by `metric_type`, `source_key`, `device_id`,
and inclusive `start`/`end` on `measured_at`, ordered by `measured_at` then
`id`, as one bounded page (`limit` 1–500 + `offset`, with a bounded COUNT
for `total` and `has_more`). No endpoint loads unlimited history into memory
(ADR-0005). `GET /health/records/{id}` fetches one row or `404`.

## What Tasks A6–A8 do not do

- Device registration / sources listing / AI / reports are untouched (`501`
  where they were) — they consume these rows in later tasks through the same
  canonical shape. Sync (A7) is explicit: `POST /sync/upload` batches and
  `GET /sync/changes` pull consume and expose exactly these rows, with no hidden
  background transfer. Analytics (A8) is equally explicit and read-only:
  `GET /analytics/trends` and `GET /analytics/summary` aggregate these rows
  inside a bounded window, and `GET /analytics/readiness/latest` turns them
  into a versioned snapshot — deterministically, with no LLM
  (`docs/engineering/analytics.md`).
- No unit conversion or normalization at ingestion: the stored `unit` is the
  submitted unit, verbatim (`bpm`, `mmHg`, `mg/dL`, `kg`, `%`, `C`). The
  analytics engine converts only the documented alternates of the metrics it
  owns (e.g. sleep in `min`), and excludes + reports anything else.
- No retention, deletion, or correction endpoints — records are append-only
  in v1.
