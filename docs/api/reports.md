# Reports API — `/api/v1/reports` (Tasks A3 + A10)

Generate → fetch → render. Overview/errors: `docs/api/mobile-contract.md`.
Schemas: `backend/app/schemas/report.py`. Service: `app/services/report_service.py`.

**Status:** **implemented (Task A10)** — deterministic and versioned: every
number in the structured payload comes from the A8 analytics engine, the body
is factual Markdown, and generation runs synchronously (a stored report is
immediately `ready`; no polling loop is required in practice).

All endpoints require `Authorization`.

## POST `/api/v1/reports` — 202 (request)

Request (`ReportRequest`):

```json
{
  "key": "weekly_summary",
  "title": "Week 40 summary",
  "params": {"start": "2026-09-26", "end": "2026-10-02"}
}
```

- `key` — one of the four supported report kinds (pattern
  `^[a-z0-9_]{1,128}$`; anything else is `422`):
  `weekly_summary` (default window: the last 7 calendar days, inclusive),
  `monthly_summary` (last 30 days), `custom_range` (explicit `params`), and
  `doctor_summary` (adds a profile sliver: name, age, gender, height, weight).
  One report per `(user, key)` — re-requesting the same `key` regenerates the
  existing report rather than duplicating it.
- `title` — optional display name, max 200 (defaults to the `key`).
- `params` — optional date window (`YYYY-MM-DD`); `start`/`end` travel
  together (partial → `422`), `start ≤ end` (reversed → `422`), at most
  90 days inclusive (over-long → `422`).

Response 202 (`ReportMetadata`):

```json
{
  "id": 11,
  "key": "weekly_summary",
  "title": "Week 40 summary",
  "status": "ready",
  "created_at": "2026-10-03T10:30:00Z",
  "updated_at": "2026-10-03T10:30:00Z"
}
```

Errors: `401`, `422` (bad `key` pattern, unknown `key`, bad window).

## GET `/api/v1/reports` — 200 (metadata)

Paginated metadata without bodies — cheap for a report list screen.

Query: `limit` (1–500, default 50), `offset` (≥ 0).

Response (`ReportListResponse`):

```json
{
  "items": [
    {"id": 11, "key": "weekly_summary", "title": "Week 40 summary",
     "status": "ready", "created_at": "2026-10-03T10:30:00Z",
     "updated_at": "2026-10-03T10:31:00Z"}
  ],
  "page": {"limit": 50, "offset": 0, "has_more": false, "total": 1}
}
```

Errors: `401`, `422`.

## GET `/api/v1/reports/{report_id}` — 200 (status + retrieval)

Full report including content.

Response (`ReportRead`):

```json
{
  "id": 11,
  "key": "weekly_summary",
  "title": "Week 40 summary",
  "status": "ready",
  "created_at": "2026-10-03T10:30:00Z",
  "updated_at": "2026-10-03T10:30:00Z",
  "body": "# Weekly Summary\n\nPeriod: 2026-09-26 to 2026-10-02.",
  "payload": {"days": 7}
}
```

- `status` enum: `pending` → `running` → `ready` | `failed`. Generation is
  synchronous, so a stored report is always `ready`; the other values exist
  for future async work — branch on the enum, not on `== "ready"` alone.
- `body` — factual Markdown report text (deterministic: period, record
  counts, readiness line, no diagnosis); `null` only while pending/running.
- `payload` — structured extras (open object; tolerate unknown keys). The
  A10 structured report carries: `key`, `period {start,end}`, `record_count`,
  `metrics[]` (one block per metric: aggregates + `trend`/`baseline` +
  chart-ready `chart` points), `readiness` (A8 snapshot or `null` with
  `readiness_notes` explaining why), `coverage`, `sources`, `limitations[]`
  (partial coverage / truncation / "not a medical diagnosis"), `algorithm`
  and `analytics_algorithm` refs, and `ai_contract_version`. Bounds: at most
  12 metrics and 90 days per report — truncation is stated in
  `limitations`, never silent.
- Errors: `401`, `404 not_found` (unknown id or another user's report),
  `422`.

## Recommended client flow

1. `POST /reports` → keep the returned `id`.
2. `GET /reports/{id}` — ready immediately; poll only if you implement the
   future async path (back off 2–3 s → 10 s).
3. `ready` → render `body` (Markdown) and the structured `payload`;
   `failed` → offer retry (`POST` again with the same `key`).
4. Persist finished reports locally for offline reading; `id` is stable.
