# Task A6 Report — Health-Data API (records create/read/filter/paginate/dedupe)

Date: 2026-10-03. Environment: Windows 11, VS Code terminal (PowerShell),
Python 3.13, offline wheel environment. Read first:
`docs/engineering/task-a3-report.md`, `docs/api/health.md`,
`docs/domain/health-data.md`.

Goal: implement the source-agnostic health-data behavior behind the contracts
frozen in Task A3 — create/read canonical `HealthRecords` with filters,
pagination, deterministic deduplication, provenance, and per-user
authorization — with technical-only validation and no frozen shape changed
(additive-only v1).

## Files created

```text
backend/alembic/versions/c73afa41d209_a6_health_source_seed.py
                                        idempotent seed of the three canonical
                                        health_sources (manual, apple_health,
                                        google_fit); downgrade deletes them
backend/tests/test_health_records_a6.py 36 tests (see below)
docs/domain/health-data.md              canonical-record domain doc (new)
docs/engineering/task-a6-report.md      (this report)
```

## Files changed (no new runtime dependencies)

```text
backend/app/schemas/health_record.py    technical validation: StrictFloat on
                                        value fields (rejects bools/NaN/inf),
                                        finite/blank/at-least-one-value rules,
                                        source_record_id on the create body,
                                        body user_id rejected (ADR-0002)
backend/app/repositories/health_record_repository.py
                                        get_for_user / count_for_user /
                                        list_for_user (limit+offset, ordered
                                        measured_at+id) / find_duplicate /
                                        _filtered (ownership first)
backend/app/repositories/health_source_repository.py
                                        KNOWN_SOURCES constant
backend/app/repositories/device_repository.py
                                        get(device_id) for ownership checks
backend/app/services/health_record_service.py
                                        create_record (dedup pre-check +
                                        IntegrityError race fallback, source/
                                        device resolution, naive-UTC
                                        measured_at, HealthProvenance row),
                                        get_record (404 foreign/missing),
                                        list_records (401 dead user, 422
                                        start>end, PageMeta total/has_more)
backend/app/api/records.py              three real endpoints (no more 501);
                                        thin handlers; POST returns 201 or
                                        200 via injected Response; HEALTH_
                                        RESPONSES 401/422
backend/app/api/v1.py                   records router declares HEALTH_RESPONSES
backend/tests/test_openapi_a3.py        record ops move to IMPLEMENTED and
                                        CREDENTIAL (401) operations
backend/tests/contract_examples.py      create example carries source_record_id
backend/tests/test_domain_a2_part1.py   alembic head assertion c73afa41d209
docs/api/health.md                      rewritten for A6 (filters, dedup, 200
                                        vs 201, source_key vocabulary)
docs/api/mobile-contract.md             status 16/32 live, catalog rows 13–15,
                                        checklist
docs/api/openapi-notes.md               records declare 401/422 (+404 fetch),
                                        no 501 for records
docs/engineering/development.md         fourth migration revision documented
README.md                               tasks A1–A6
```

## Behavior delivered

- **Source-agnostic by construction:** the record body carries `source_key`
  (stable string) + `source_record_id` (vendor id) + `device_id` — no
  Android/iOS field exists in any model, schema, service, test, or doc.
  Unknown keys are stored as-is (display name falls back to a title-cased
  key), so new integrations are additive with no code change.
- **Authorization:** identity only from the token; body `user_id` is `422`;
  every read scopes to the caller; foreign/unknown record ids are `404`;
  tokens for deleted accounts are `401`.
- **Create:** POST → `201` with `HealthRecordRead`; `measured_at` normalized
  to naive UTC; foreign/unknown `device_id` is `422` (never silently
  dropped); a `health_provenance` row (`ingested`) records source, device,
  original vs ingestion time.
- **Read/filter/paginate:** GET list filters `metric_type`, `source_key`,
  `device_id`, inclusive `start`/`end`; ordered `measured_at` then `id`;
  `limit` 1–500 + `offset`; one bounded COUNT for `total`, `has_more` for
  the next page; `start > end` is `422`. GET by id fetches one row or `404`.
- **Dedup:** tuple `(user, metric_type, measured_at, source_id,
  source_record_id)` — values deliberately excluded. Re-post returns the
  stored row with `200` (vs `201` for a new row) and does not duplicate
  provenance; equal readings from different vendor ids/times/sources/users
  stay distinct rows.
- **Validation is technical only:** required metric/timestamp, at least one
  value slot, finite numbers (bools/NaN/inf rejected), trimmed text (blank
  = absent) — medically unusual values (220 bpm) are accepted as-is.


## Tests (36 in `test_health_records_a6.py` + updated contract tests)

| Area | Tests |
| ---- | ----- |
| Auth boundary | all three verbs need a token; forged token; token for a deleted account |
| Create/read | canonical shape round-trip, body never carries identity, get-one, unknown id 404, cross-user isolation, default `manual` source, composite (BP) and text values stored |
| Filters | metric, inclusive date range, start>end 422, source, device, combined narrowing, ordering by measured_at then id |
| Pagination | full page walk, limit bounds, filtered pages keep the same total |
| Dedup | re-post → 200 + stored row, equal values not dedup, per-source/per-time/per-user scoping, duplicate repost adds no provenance |
| Validation | missing value/metric/timestamp, malformed types, non-finite at schema level, unknown/foreign device 422, rejected create stores nothing, medically unusual accepted, vendor `extra` survives round-trip |
| Provenance | source, device, original `measured_at` vs ingestion `created_at` preserved |

Quality gate (all verified via `$LASTEXITCODE`):
`pytest tests/` → **293 passed**; `ruff check app tests` → clean;
`ruff format --check app tests` → 66 files already formatted;
`alembic current` → `c73afa41d209 (head)` after `upgrade head`;
`test_openapi_a3.py` / `test_contracts_a3.py` green with record ops marked
implemented (16 of 32 operations live).

## Issues found and fixes during A6

1. **pydantic coerces `True` → `1.0`**, and JSON may carry `NaN`/`Infinity`
   literals that `json.loads` accepts. Fix: `StrictFloat` on all value fields
   plus an explicit `math.isfinite` guard — booleans and non-finite numbers
   are `422` before touching the database.
2. **`user_id` in the create body** would silently override ADR-0002 if a
   client sent it (extra fields are otherwise tolerated for forward
   compatibility). Fix: a `mode="before"` validator rejects exactly that key
   with a clear message, while still round-tripping other unknown fields.
3. **POST 201 vs 200** — FastAPI does not let a route change its declared
   status per call. Fix: inject `Response` in the handler and set
   `response.status_code = 200` on an idempotent re-post; no route mutation,
   OpenAPI still documents 201 + 200.
4. **Test DB uses `create_all`, not migrations**, so the A6 seed migration is
   invisible to tests. Fix: tests `get_or_create` sources from
   `KNOWN_SOURCES` instead of assuming seeded rows; the migration is still
   verified by `alembic upgrade head` + the head assertion in
   `test_domain_a2_part1.py`.
5. **Ruff format/import drift.** First gate run failed: one `I001` (import
   order in a test helper) and two files needing reformat. Fix:
   `ruff check --fix` + `ruff format`, then re-ran the whole gate green.
6. **Docs drift on operation counts.** Updating `mobile-contract.md`
   initially duplicated catalog rows 13–15 (new ✅ rows inserted while the
   old ⏳ rows remained). Fix: removed the stale rows and recounted the
   summary (16 live / 16 placeholders of 32).

## What is intentionally not in Task A6

- Devices registration/status, sources listing, sync upload/changes,
  analytics, AI, and reports remain `501` — later tasks consume these rows
  through the same canonical shape.
- No unit conversion at ingestion: `unit` is stored verbatim; canonical
  conversion belongs to analytics/reports.
- No retention, deletion, correction, or bulk-import endpoints — records are
  append-only in v1 (dedup is the only write-time special case).
- No rate limiting on records (the A4 limiter covers only `/auth`).
- No clinical validation and no `Retry-After`-style additions — by design.

## Remaining follow-ups

- `source_key` vocabulary grows by code constant today (`KNOWN_SOURCES`);
  a seeding endpoint or admin flow may be wanted once integrations ship.
- Dedup pre-check + unique constraint covers races within one SQLite
  database; a multi-writer deployment would need the same guarantees from
  the shared store.
- `has_more`/`total` do one COUNT per page — fine at v1 scale; switch to a
  cheaper estimate if tables grow large.

## Success-condition checklist

1. Create/read/filter/paginate canonical records behind the frozen A3
   contract — done (`records.py`, `health_record_service.py`).
2. Source-agnostic: no platform-specific field anywhere; `source_key` +
   `source_record_id` + `device_id` only — done (grep-clean; documented in
   `docs/domain/health-data.md`).
3. Technical-only validation with provenance on every write — done
   (`_finite_*`/`_trimmed_*`/`_value_required`, `HealthProvenance`
   "ingested" row).
4. Per-user authorization: 401 unauthenticated, 404 foreign reads, body
   `user_id` rejected — done (`test_health_records_a6.py` auth/cross-user
   tests).
5. Deterministic dedup with idempotent 200 re-posts, values excluded from
   the key — done (dedup test group).
6. No frozen shape changed; additive-only (`source_record_id`, `source_key`
   filter); OpenAPI complete with record ops implemented — done
   (`test_openapi_a3.py`, `test_contracts_a3.py`).
7. Automated tests for every rule above — done (36 new tests; suite 293
   green).
8. Docs updated: `docs/api/health.md`, `docs/domain/health-data.md` (new),
   `mobile-contract.md`, `openapi-notes.md`, `development.md`, README —
   done.
9. Quality gate green: pytest 293 passed; `ruff check` clean;
   `ruff format --check` clean; `alembic current` → `c73afa41d209` — done.
