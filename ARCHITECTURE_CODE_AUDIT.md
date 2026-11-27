# Architecture & Code Audit: Sync and Health Data Systems
## 2. Repository Scope and Files Inspected

The audit covers the full Test-P1 workspace. The backend is E:\1\Test-P1\backend (FastAPI + SQLAlchemy 2.0 + SQLite/Alembic). The mobile app is E:\1\Test-P1\mobile (Flutter).

### Backend files inspected
| File | Purpose |
|---|---|
| `app/api/sync.py` | `/sync/status`, `/sync/upload`, `/sync/changes` endpoints |
| `app/services/sync_service.py` | `SyncService` — layered idempotency, per-record store, cursors |
| `app/services/health_record_service.py` | `HealthRecordService.create_record`, `log_measurement`, dedup, transactions |
| `app/repositories/health_record_repository.py` | CRUD + `find_by_client_record_id`, `find_duplicate`, ownership-scoped queries |
| `app/repositories/health_source_repository.py` | `KNOWN_SOURCES`, `get_or_create`, `get_by_key` |
| `app/repositories/sync_batch_repository.py` | `get_for_user`, `create` |
| `app/repositories/sync_state_repository.py` | `get`, `list_for_user`, `upsert` |
| `app/models/health.py` | `HealthRecord`, `HealthSource`, `HealthProvenance`, `SyncState`, `SyncBatch`, `Device` |
| `app/schemas/sync.py` | `SyncUploadRequest`, `SyncUploadResponse`, `SyncRecordInput`, `SyncChangesResponse`, `MAX_SYNC_BATCH` |
| `app/schemas/health_record.py` | `HealthRecordCreateRequest`, `HealthRecordRead`, validation rules |
| `app/schemas/health.py` | `HealthResponse`, `ReadyResponse` |
| `app/api/health.py` | `/health`, `/ready` |
| `app/db/session.py` | SQLite engine, `SessionLocal`, `get_db` |
| `app/db/base.py` | Declarative base |
| `app/api/deps.py` | `require_user`, `AuthContext` |
| `app/core/security.py` | Token signing/verification |
| `app/core/errors.py` | `ApiException`, error envelope |
| `app/core/config.py` | `Settings` |
| `alembic/versions/72ffbe210b19_a7_sync_batches_and_client_record_id.py` | Sync batch + client_record_id migration |
| `alembic/versions/c73afa41d209_a6_health_source_seed.py` | Health source seed migration |
| `alembic/versions/d67dc254f790_a2_canonical_domain_model.py` | Canonical model migration |
| `tests/test_sync_a7.py` | A7 sync integration tests |
| `tests/test_health_records_a6.py` | A6 health records integration tests |
| `tests/conftest.py` | Isolated SQLite session fixture |

### Mobile files inspected
| File | Purpose |
|---|---|
| `lib/core/features/sync/sync_engine.dart` | Sync worker: register, bounded upload, cursor download |
| `lib/core/features/sync/sync_repository.dart` | Thin bindings over ApiClient (never throws) |
| `lib/core/features/sync/sync_controller.dart` | Riverpod state container for the sync card |
| `lib/core/features/sync/sync_lifecycle.dart` | SyncLifecycle, SyncForegroundObserver |
| `lib/core/features/sync/sync_providers.dart` | Riverpod providers |
| `lib/core/database/local_database.dart` | LocalDatabase singleton, health_records + sync_meta tables |
| `lib/core/database/sync_meta_store.dart` | SyncMetaStore — cursor/last-sync per owner key |
| `lib/core/network/sync_dtos.dart` | DTOs (HealthSourceRef, SyncUploadRequest, SyncChangesResponse, SyncChange) |
| `lib/core/features/health/health_sample.dart` | RawHealthSample, DeviceKindName enum |
| `lib/features/records/data/health_record_repository.dart` | Local persistence, pending batches, applyServerRecord |
| `lib/features/records/data/health_record_local.dart` | HealthRecordLocal entity with clientRecordId, syncState |

### Not fully inspected (declared in §20)
- Mobile Flutter tests for `sync_engine.dart`, `sync_repository.dart`, `sync_controller.dart` were not opened in depth because they are not present as test files under `mobile/test/`.
- `backend/app/api/v1.py`, `backend/app/api/records.py`, `backend/app/services/device_service.py` inspected only at routing level.
- No production mobile build was executed (no device/emulator available).

## 1. Executive Summary

This report audits the Mobile ↔ Backend Synchronization System and the Health Data Domain of the Test-P1 repository. The audit is evidence-based; every finding is tied to exact file paths and line numbers. No source files were modified.

**Bottom line:** The codebase implements a coherent local-first sync design with layered idempotency (client-generated `client_record_id` + per-user unique constraint + batch-level `client_id` unique constraint), explicit per-record outcomes (`accepted`/`duplicated`/`rejected`/`failed` — nothing silently dropped), and a deliberate single-request-at-a-time guard at the mobile engine level. The design is operationally sound, but several correctness, reliability, and maintainability problems exist.

**Highest-priority categories:**

| Category | Severity | Why |
|---|---|---|
| No database-level lock on the mobile sync worker | Critical | `_running` flag is process-local; two app instances/processes can both execute a full sync run. |
| Backend record-level (`_store`) writes do not run in one transactional batch | High | Partial batch can commit; retries reclassify as "duplicated" — deliberate tradeoff, no documented rollback. |
| `create_record` commits separately from `upload` batch commit | High | Crash between commits leaves batch metadata missing; retry re-dedups stored prefix but re-runs entire batch. |
| Mobile engine single-run guard is process-local, not durable | High | App restart mid-sync loses progress; API timeout restarts run. |
| Rejected/failed records never re-uploaded | High | Rejected records stay rejected; failed records stay pending but skip-set prevents re-upload this run. |
| Backend does not validate source_key at upload time | Medium | Source may be delisted later, leaving source_id=null in sync state. |
| Backend cursor is naive-UTC without timezone | Medium | SQLite stores wall time; risk of cursor misinterpretation. |
| Mobile schema has no FK from server_record_id | Low/Medium | `server_record_id` is a logical link only. |
## 3. Current Architecture Overview

**Boundary:** The app is **local-first**: the device owns the full raw health history in SQLite (`LocalDatabase`), and the backend is an explicit, bounded, retry-safe sync endpoint (`/sync/upload`, `/sync/changes`) over a frozen contract (ADR-0003, ADR-0005, ADR-0002). The mobile sync subsystem is a **worker** (`SyncEngine`) that runs in a single pass: register device → upload bounded batches → download changes via cursor → persist bookkeeping.

**Dependency direction:**
- `SyncEngine` depends on `DevicesRepository`, `HealthRecordRepository`, `SyncRepository`, `SyncMetaStore` (all injected), plus `HealthRecordLocal` (value object).
- `SyncRepository` depends only on `ApiClient`.
- `HealthRecordRepository` depends on `LocalDatabase` (SQLite executor).
- Backend: `api → SyncService → (HealthRecordService | Repositories) → Repository → Session/Engine`.
- `SyncService` depends on `HealthRecordService` (for per-record `create_record`) and on repositories.
- `HealthRecordService` owns the *canonical* health ingestion logic (dedup, source/device resolution, provenance, transactions).

**Layers (backend):** API → Service (`SyncService`) → Service (`HealthRecordService`) → Repository → Session/Engine. ORM models (`HealthRecord`, etc.) sit between repository and session.

**Layers (mobile):** UI (`SyncStatusCard`) → Controller (`SyncController`) → Engine (`SyncEngine`) → Repositories → Database.

**Unhealthy coupling points (verified by inspection):**
1. `sync_providers.dart` creates `SyncMetaStore` by awaiting `LocalDatabase.instance.database` inside the provider closure. If `LocalDatabase` is not initialized, the provider will suspend. No error handling.
2. `sync_controller.dart` reads `recordsOwnerStoreProvider` and `healthRecordRepositoryProvider` directly inside the notifier. The providers are resolved lazily, but the notifier's `run()` method can throw if a provider is in an invalid state.
3. `SyncEngine` imports `health_record_local.dart` and `health_record_repository.dart` — the domain entity and the local repository — making the engine **depend on the local data layer**, which is the wrong direction (the engine should only depend on an abstraction of "records").
4. `SyncEngine` calls `recordsRepository.pendingBatch(...)`, `recordsRepository.markSynced(...)`, `recordsRepository.markRejected(...)`, `recordsRepository.applyServerRecord(...)` directly. These are database operations, not domain operations. The engine is doing persistence work.
5. The mobile app's health domain (`features/records`) imports the local database (`core/database`), and the sync engine (in `core`) imports the records data layer (`features/records`). This is a cross-layer dependency that violates the clean-boundary principle: `core` (framework/port) should not import `features` (innermost).

**Good practices observed:**
- The API schema (`SyncUploadRequest`, `SyncRecordInput`, etc.) is **not** imported into the backend service layer; service layer uses its own DTOs for internal classification.
- The mobile sync DTOs in `sync_dtos.dart` are *local* DTOs (not sharing code with the backend), which is correct for a separate client app.
- Backend has explicit ownership enforcement (`user_id` in every query).
- Backend `HealthRecordService.create_record` uses an `IntegrityError` race fallback for the dedup tuple.
- Mobile `SyncEngine` has a single-run guard (`_running` flag), per-source batching, and a bounded `skip` set for failed records.
- Backend has a server-side dedup tuple unique constraint `(user_id, metric_type, measured_at, source_id, source_record_id)`.
- Backend has a `client_record_id` unique constraint per user.
## 4. End-to-End Sync Flow

### 4.1 Mobile: device source → local storage
**Production path:** The app collects readings via `HealthBridge` (referenced in `health_sample.dart` and `health_gauge_test.dart`) which produces `RawHealthSample` objects. A metric mapper converts each sample into a `HealthRecordLocal` with `ownerKey`, `clientRecordId`, `metricType`, `valueNum`, `valueNumSecondary`, `valueText`, `unit`, `measuredAtUtc`, `sourceKey`, `deviceId`, `sourceRecordId`, `extra`, `syncState='pending'`, `createdAtUtc`, `updatedAtUtc`.

`HealthRecordRepository.create()` inserts the row into `health_records` with `sync_state='pending'`. The engine then selects pending rows for upload.

### 4.2 Mobile: record transformation before upload
`SyncEngine._uploadAll()` groups pending records by `sourceKey`, generates a batch-level `clientId` via `_batchId()`, maps to `SyncUploadRecord`, and calls `syncRepository.upload()`. `extra` is sent as a `Map<String, Object?>` under the key `'raw'` (lines 456–459 of `sync_engine.dart`), which the backend's `create_record()` `extra` field receives.

**Finding 5.2-1 (Confirmed):** `extra` is stored as raw JSON string on the device, then re-serialized back to a map during upload. If the original `extra` contained non-serializable values, this round-trip could change the payload.

### 4.3 Mobile: download
`_downloadAll()`:
1. Lists local sources to determine which `sourceKey` values to pull.
2. For each source, reads the local `downloadCursor` from `SyncMetaStore`.
3. Paginates `GET /sync/changes` with `since=cursor`, `limit=200`, up to 25 tries.
4. For each `SyncChange` with `op='upsert'` and non-empty `record`: calls `applyServerRecord()` which upserts by `server_record_id`, then by `client_record_id='server-<id>'`, then by dedup-tuple content match, else inserts.
5. Writes the new `nextCursor` to `SyncMetaStore`.

### 4.4 Record ID generation
- **Client record ID** (`clientRecordId`): generated **once** per row on the device (UUID-like), stored in local DB. It is the idempotency key the contract requires.
- **Server record ID**: assigned by backend on insertion (`health_records.id`).

### 4.5 Backend: receipt and return
`POST /sync/upload` → `SyncService.upload(user_id, payload)`:
1. `batches.get_for_user(user_id, client_id)` — if found, **replays** stored result (lines 253–265).
2. For each record: resolve `source_key` → `source_id`; validate; check `find_by_client_record_id` → `duplicates++` or `rejected[]`; else `self.health.create_record(...)` which verifies user, resolves source/device, checks dedup tuple, inserts, adds provenance, commits.
3. After the loop: if `accepted + duplicates > 0`, compute `next_cursor = now.isoformat()` and upserts into `sync_states`.
4. Creates `sync_batches` metadata row; commits session.

### 4.6 Backend: download
`GET /sync/changes`: parses `since` as `"<naive_utc_iso>|<record_id>"` (422 if malformed). Queries `health_records` where `user_id == user_id` and `(updated_at, id) > watermark`, ordered by `updated_at, id`, limited to `limit`. Returns `changes[]` (each with `op='upsert'`, `record_id`, `changed_at`, `record` = `HealthRecordRead`). `next_cursor` = `_change_cursor(rows[-1])` if page is full, else echoes client's `since`.

### 4.7 Delivery summary
```
Mobile (HealthBridge + MetricMapper) → HealthRecordRepository.create() [local DB, pending]
  → SyncEngine.run() → _uploadAll() → per source batch: SyncUploadRequest
      → SyncRepository.upload() → POST /sync/upload → SyncService.upload()
          → per record: HealthRecordService.create_record() (self-commit)
          → next_cursor in sync_states (upload watermark)
          → sync_batches row (batch metadata)
      → markSynced / markRejected / keep-failed-as-pending
  → _downloadAll() → GET /sync/changes
      → SyncService.changes() → applyServerRecord() per change (upsert/insert)
      → writeDownloadCursor()
  → writeLastSyncAt()
```