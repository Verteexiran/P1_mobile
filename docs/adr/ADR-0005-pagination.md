# ADR-0005: Offset Pagination for History, Cursors for Sync

Status: Accepted — 2026-10-03 (Task A3)

## Context

Two different pagination needs exist. History browsing (records, devices,
reports) wants stable, jump-to-page UX and simple parameters. Incremental
synchronization wants a resumable watermark that never skips or repeats
changes even while data is being written concurrently.

## Decision

- **Offset pagination** for all list endpoints (`GET /health/records`,
  `GET /devices`, `GET /reports`): `limit` (1–500) + `offset` (≥ 0) in,
  `page: {limit, offset, has_more, total}` out. `total` is optional
  (`null` when counting is expensive) so clients must not depend on it.
- **Cursor pagination** exclusively for `GET /sync/changes`: opaque
  `since` / `next_cursor` strings plus `has_more`. Cursors are server-owned;
  clients store and echo them but never parse or construct them. The
  `sync_states` table persists one cursor per (user, source).
- The two styles are never mixed on one endpoint; `SyncUploadResponse`
  returns `next_cursor` so the upload acknowledgment and download watermark
  stay aligned.

## Consequences

- Mobile UX can jump to arbitrary history pages with one call each; code is
  trivial on both platforms.
- Sync is robust against concurrent writes: resuming from a stored cursor
  can skip or duplicate nothing — a requirement offset cannot meet.
- `total` being optional keeps list queries cheap on SQLite as data grows.
- Trade-off accepted: offset pages can shift when rows are inserted at the
  top; acceptable for read-mostly history screens, and documented so clients
  refetch on inconsistency.
