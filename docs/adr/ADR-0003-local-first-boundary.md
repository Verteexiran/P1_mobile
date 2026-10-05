# ADR-0003: Local-First Boundary — Explicit Server Operations Only

Status: Accepted — 2026-10-03 (Task A3)

## Context

Health data is sensitive, high-volume, and mostly needed *on the device*.
Designing the backend as a full mirror of every raw measurement would bloat
storage, widen privacy exposure, and make offline behavior an afterthought.
The product is explicitly local-first: the app must be fully usable offline.

## Decision

The server never assumes it owns the complete raw history. It supports only
the explicitly documented operations (see `docs/api/mobile-contract.md` §4):

- **Upload is deliberate:** `POST /sync/upload` (bounded, idempotent batches)
  and `POST /health/records` (single record) — the app chooses what leaves
  the device; there is no "push everything" endpoint.
- **Download is incremental:** `GET /sync/changes` with opaque cursors, so
  clients pull only what changed server-side.
- **Reads serve server-computed features:** readiness/trends/summary, AI
  context, reports — reasons the server needs *some* records.
- **State the server keeps:** account/profile, devices, per-source sync
  cursors, selected `health_records`, derived tables
  (`readiness_results`, `reports`, `conversations`). Everything else
  (full raw history, UI state, caches) stays local.
- **AI data sharing is allow-listed:** only `context.include` items
  (`readiness`, `recent_records`) are attached to a model request.

The full local/sent/stored matrix is normative in
`docs/api/mobile-contract.md` §4 and `docs/api/sync.md`.

## Consequences

- Offline-first is enforced by architecture, not convention: no endpoint
  exists that requires the whole history to be uploaded first.
- Storage grows with *feature usage*, not device lifetime.
- Privacy story is auditable: what the server stores maps 1:1 to documented
  endpoints.
- If a future feature needs more raw data, it must add an explicit operation
  and update the boundary table — a conscious, reviewable expansion.
