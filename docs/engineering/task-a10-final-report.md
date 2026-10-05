# Task A10 — Final Report: devices, reports, API/security review, backend freeze

Date: 2026-10-04. Environment: Windows 11, VS Code terminal (PowerShell),
Python 3.13 venv (`backend/.venv`). Baseline at start: 571 tests green,
ruff clean, alembic head `a8b7c6d5e4f3`.

## Context

Task A10 completes Test-P1: the last two placeholder domains (`/devices`,
`/reports` — `501 not_implemented` since A3) become real, the whole API gets
a final security/contract review, and the backend is documented as frozen for
the mobile teams. Contract strategy stays ADR-0004: **additive-only v1** —
no frozen shape changed; the work rides entirely on the A3 contracts.

## What was built

### Devices (5 operations, `api/devices.py` → `services/device_service.py`)

- `POST /devices` — registration idempotent per `(user, external_id)`;
  replay answers 200 with the stored row, first insert 201, a uniqueness race
  maps to `409 conflict` (never transfers ownership). `source_key` follows the
  sync vocabulary rule: known keys (`manual`, `apple_health`, `google_fit`)
  are created on first use so fresh databases behave like production;
  anything else is `422` — clients cannot invent vocabulary.
- `GET /devices` — bounded page (`limit` 1–500, `PageMeta`).
- `GET /devices/sources` — the registered source list (read-only).
- `GET /devices/{id}`, `GET /devices/{id}/status` — ownership-scoped; a
  foreign or unknown id is `404`, never a leak. Status is derived from the
  device's latest stored record: `never_synced` / `synced` (≤ 7 days) /
  `stale` (> 7 days); `error`/`unknown` remain in the enum for future use.

### Reports (3 operations, `api/reports.py` → `services/report_service.py`,
`repositories/report_repository.py`)

- Four report kinds (stable keys): `weekly_summary` (last 7 days),
  `monthly_summary` (last 30), `custom_range` (explicit window), and
  `doctor_summary` (adds a profile sliver: display name, age, gender,
  height_cm, weight_kg — never credentials). Unknown or malformed keys are
  `422`; partial, reversed, or > 90-day windows are `422`.
- **Every number comes from the A8 analytics engine** (`summary`, `trends`,
  `latest_readiness`): metric aggregates, chart points, trend/baseline refs,
  coverage, sources, and the embedded readiness snapshot. The Markdown body
  is deterministic facts (period, record counts, readiness line) — the AI
  narrative may quote these numbers only through the A9 contract
  (`ai_contract_version` is echoed in the payload); no LLM runs anywhere in
  the report path.
- Explicit bounds with stated effects: ≤ 12 metrics per report (truncation
  is listed in `limitations`, never silent), ≤ 90 days, ≤ 20 000 samples,
  ≤ 500 page size. `limitations[]` always ends with "not a medical
  diagnosis".
- One row per `(user, key)`: re-request regenerates the stored row (A3
  contract), lists return metadata only, foreign/unknown ids are `404`.
- Report algorithm identity: `report.structured_payload` `1.0.0`
  (`report_ref()`), next to the analytics pipeline ref and the AI contract
  version, so a stored report cites exactly what produced it.

### Wiring and exports

- `api/v1.py`: routers now use `DEVICE_RESPONSES` / `REPORT_RESPONSES`
  (401/422 + per-operation 404/409); the `501` entries were removed from
  `ERROR_RESPONSES`/`PUBLIC_RESPONSES` — **no operation declares 501
  anymore**.
- `services/__init__.py` exports `DeviceService`, `ReportService`;
  `repositories/__init__.py` exports `ReportRepository`.
- `test_openapi_a3.py`: `DEVICE_OPERATIONS`/`REPORT_OPERATIONS` moved into
  `IMPLEMENTED_OPERATIONS`; added credential 401, foreign-id 404, and
  device 409 expectations.

### Tests (+43 → 614)

- `tests/test_devices_a10.py` (19): auth boundary, canonical shapes,
  idempotent replay, unknown/blank source rejection, known-key auto-create,

## Security review (final, whole API)

Method: read every router/service/repository added since A3 plus a
codebase-wide search for credential/secret/token handling, `logger`/`print`
statements, `debug` flags, and `501` stubs; re-checked the classic API risks
(IDOR, mass assignment, enumeration, unbounded work) against each domain.

**Verified clean**

1. **Identity is token-only (ADR-0002).** No request body or query carries
   `user_id`; every new handler passes the `require_user` context down.
   A token for a deleted account is `401 unauthorized` before any work.
2. **No IDOR.** All reads are user-scoped queries (`get_for_user`,
   `WHERE user_id = ...`); foreign/unknown ids answer `404 not_found`, so
   existence never leaks across accounts (devices, reports, records, AI,
   readiness — asserted by tests in every domain).
3. **No mass assignment.** Requests bind to strict Pydantic models; ORM rows
   are never returned directly, and `ReportRead`/`DeviceRead` expose only
   contract fields (no `user_id`, no hashes, no internal FKs beyond the
   documented `source` ref).
4. **No credential/PHI leakage.** No `password_hash`, token, or code appears
   in any response or log line; the doctor report carries only
   `display_name`/`age`/`gender`/`height_cm`/`weight_kg` — never email,
   phone, or identifiers. `logger` usage in app code logs events, not
   payloads; there are no `print`/`breakpoint` statements.
5. **Vocabulary and input control.** `source_key` is an allow-list (seeded
   keys only, else `422`); report `key` is pattern-checked by the schema and
   allow-listed by the service; all list endpoints are bounded (1–500),
   report windows ≤ 90 days, ≤ 12 metrics, ≤ 20 000 samples — the analytics
   layer refuses overflow with an explicit `422` instead of computing on a
   subset.
6. **No LLM in the report path.** Reports invent nothing: numbers are A8
   outputs, narrative is template facts, and AI text may only attach through
   the A9 contract (quota'd, validated, stored) — consistent with
   `docs/engineering/ai-contract.md`.
7. **Envelope and rate limiting unchanged.** All new failures use the
   ADR-0001 envelope with safe messages; auth endpoints keep the A4
   sliding-window limiter (429 + `Retry-After`). Report/device work is
   synchronous but bounded (above) — the accepted substitute for per-route
   rate limits, recorded here as a deliberate decision.

**Findings fixed during the review** — see API review below (status derived
instead of a fake stored field; window off-by-one; a formatting bug in the
coverage limitation; stale `501` declarations and doc counts).

## API review (contract correctness)

1. **`Report` has no `status` column (A2).** Instead of a migration, status
   is derived from the stored row: content present ⇒ `ready`. The frozen
   enum keeps `pending`/`running`/`failed` for a future async path; mobile
   must branch on the enum. No schema change ⇒ alembic stays at
   `a8b7c6d5e4f3`.
2. **Default windows were off by one** (`today - span` yields 8/31 inclusive
   days) — fixed to `today - (span - 1)` so defaults are exactly 7/30 days;
   asserted in `test_default_weekly_window_is_seven_inclusive_days`.
3. **`build_limitations` had an invalid f-string format spec** (the percent
   format was swallowed by the sentence) — fixed and covered by the
   truncation/coverage tests.
4. **`SummaryMetric` carries no `unit`** — the metric block takes the unit
   from the A8 trend series (which does), keeping the payload shape stable.
5. **`501` was still declared globally** in `ERROR_RESPONSES`/
   `PUBLIC_RESPONSES` — removed; devices/reports routers now declare exactly
   what they can return (401/422 + 404 + device 409), matching the
   per-domain pattern of A5–A9.
6. **Docs drift found and corrected:** endpoint-catalog counts (now 29
   paths / 34 operations), stale AI rows and placeholder marks in
   `mobile-contract.md`, `501` mentions in `openapi-notes.md`, `health.md`,
   `reports.md`, `README.md`, `development.md`, and the OpenAPI description
   in `main.py`.
7. **Accepted quirks (documented, contract-frozen):** `POST /reports`
   answers `202` per A3 although generation is synchronous; `custom_range`
   without `params` falls back to the 7-day window; `_window_sources` uses an
   inner join, so records ingested without a source show an empty `sources`
   list (asserted in tests).

## Files changed (Task A10)

```text
backend/app/api/devices.py                    501 → DeviceService handlers + DEVICE_RESPONSES
backend/app/api/reports.py                    501 → ReportService handlers + REPORT_RESPONSES
backend/app/api/v1.py                         per-router responses; 501 declarations removed
backend/app/services/device_service.py        NEW: registry + derived status
backend/app/services/report_service.py        NEW: windows, A8 projection, narrative, bounds
backend/app/repositories/report_repository.py NEW: (user,key) upsert, scoped reads, pages
backend/app/repositories/device_repository.py get_for_user ownership lookup
backend/app/services/__init__.py              export DeviceService, ReportService
backend/app/repositories/__init__.py          export ReportRepository
backend/app/main.py                           OpenAPI description: A10 status, 501 retired
backend/tests/test_openapi_a3.py              DEVICE/REPORT ops implemented; 401/404/409 sets
backend/tests/test_devices_a10.py             NEW: 19 tests
backend/tests/test_reports_a10.py             NEW: 24 tests
docs/api/mobile-contract.md                   rewritten as the authoritative frozen contract
docs/api/openapi-notes.md                     per-router responses; 501 retired; counts fixed
docs/api/health.md, docs/api/reports.md       status banners + A10 behavior
docs/engineering/backend-freeze.md            NEW: freeze record + change policy
docs/engineering/task-a10-final-report.md     NEW: this report
docs/engineering/development.md               A10 adds no migration
README.md                                     A1–A10 + freeze pointer
```

## Final gate

| Check | Result |
| ----- | ------ |
| `pytest` | **614 passed** (571 → 614, +43) |
| `ruff check app tests` | clean |
| `ruff format --check app tests` | clean |
| `alembic current` / `heads` | `a8b7c6d5e4f3` (head, single, unchanged) |
| OpenAPI | 29 paths / 34 operations; no `501` anywhere; examples strict-equal |

## Follow-ups (explicitly out of scope for the freeze)

- Account deletion ("delete everything the server stores") remains a future
  task, as noted in the contract.
- Async report generation (`running`/`failed` transitions, queue) if report
  windows ever exceed the synchronous bounds.
- Per-route rate limits on report generation if abuse appears — bounded work
  is the current mitigation.

  bounded/scoped lists, sources vocabulary, ownership 404s, and the three
  live status states (`never_synced`/`synced`/`stale`).
- `tests/test_reports_a10.py` (24): auth boundary, ready-metadata +
  retrieval, algorithm refs, empty-account readiness withholding, **payload
  numbers equal to the A8 summary endpoint on the same window**, sources
  echo, readiness embedding, doctor profile sliver, 12-metric truncation
  with stated limitation, 7-day default window, all 422 window/key rules,
  one-row-per-key regeneration, payload determinism (byte-identical
  re-generation), metadata-only listing, and cross-user isolation.
