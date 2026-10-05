# Task A3 Report — API Contracts and System Boundaries

Date: 2026-10-03. Environment: Windows 11, VS Code terminal (PowerShell).
Read first: Task A1/A2 reports, `docs/engineering/stack.md`,
`docs/domain/overview.md`. Goal: freeze the backend↔mobile contract without
implementing endpoint business logic.

## Files created

```text
backend/app/core/errors.py            ApiError envelope, ApiException,
                                      9 error codes, 4 exception handlers
backend/app/core/middleware.py        RequestIdMiddleware (X-Request-ID)
backend/app/api/deps.py               require_user: the single auth boundary
backend/app/api/auth.py               6 endpoints (public + protected routers)
backend/app/api/profile.py            2 endpoints
backend/app/api/records.py            3 endpoints (health records)
backend/app/api/devices.py            5 endpoints (incl. sources + status)
backend/app/api/sync.py               3 endpoints
backend/app/api/analytics.py          3 endpoints
backend/app/api/ai.py                 2 endpoints
backend/app/api/reports.py            3 endpoints
backend/app/schemas/common.py         PageMeta, OkResponse
backend/app/schemas/auth.py           10 schemas (signup..tokens, profile ref)
backend/app/schemas/profile.py        ProfileRead, ProfileUpdate
backend/app/schemas/device.py         6 schemas (devices + sources)
backend/app/schemas/sync.py           8 schemas (status/upload/changes)
backend/app/schemas/analytics.py      8 schemas (readiness/trends/summary)
backend/app/schemas/ai.py             6 schemas (status/message contract)
backend/app/schemas/report.py         5 schemas (request/metadata/read)
backend/tests/contract_examples.py    56 canonical, strict examples
backend/tests/test_contracts_a3.py    121 schema/serialization tests
backend/tests/test_openapi_a3.py      9 OpenAPI completeness tests
backend/tests/test_errors_a3.py       10 error-envelope tests
docs/api/mobile-contract.md           PRIMARY Android/iOS contract
docs/api/openapi-notes.md             OpenAPI generation + conventions
docs/api/auth.md                      auth + profile reference
docs/api/health.md                    records + devices/sources reference
docs/api/sync.md                      local-first matrix + sync contracts
docs/api/analytics.md                 readiness/trends/summary reference
docs/api/ai.md                        capability + message contract
docs/api/reports.md                   request/poll/retrieve reference
docs/adr/ADR-0001-error-envelope.md   one envelope + request ids
docs/adr/ADR-0002-auth-context.md     identity from auth context only
docs/adr/ADR-0003-local-first-boundary.md  explicit server operations
docs/adr/ADR-0004-contract-freeze.md  501 stubs + strict examples
docs/adr/ADR-0005-pagination.md       offset vs cursor decisions
docs/engineering/task-a3-report.md    (this report)
```

Changed (no new deps): `backend/app/main.py` (middleware, error handlers,
OpenAPI title/version/description/tags), `backend/app/api/v1.py` (9 routers,
`TAGS_METADATA`, shared `ERROR_RESPONSES`), `backend/app/core/config.py`
(`app_version = 0.1.0`), `backend/app/schemas/health_record.py`
(`HealthRecordCreateRequest` without `user_id`, `HealthRecordListResponse`).

## Contracts delivered

29 operations across 25 `/api/v1` paths: 2 system probes, 6 public auth
operations, 21 protected operations (auth 2, profile 2, health records 3,
devices 5, sync 3, analytics 3, ai 2, reports 3). Every request/response has
an explicit Pydantic schema; no ORM model is ever returned. Architecture
boundaries are normative in `docs/api/mobile-contract.md` §4 (what stays
local, what is sent, why, what the server stores) and ADR-0003.

Error format (ADR-0001): `{"error": {code, message, request_id, details}}`
with codes `validation_error`, `unauthorized`, `forbidden`, `not_found`,
`method_not_allowed`, `conflict`, `rate_limited`, `internal_error`,
`not_implemented`. Security (ADR-0002): identity only from
`Authorization: Bearer` via `require_user`; no request schema carries
`user_id`.

## Dependencies

No new packages. Same pins as A1/A2 (fastapi 0.116.2, pydantic 2.13.4,
pytest 8.4.2, httpx 0.28.1, ruff 0.8.6; Python 3.13.15 venv reused).

## Commands executed

```powershell
cd C:\Users\Salar_vljd\Desktop\1\Test-P1\backend
.\.venv\Scripts\python.exe -m pytest              # 157 passed
.\.venv\Scripts\ruff.exe check .                  # All checks passed!
.\.venv\Scripts\ruff.exe format --check .         # 55 files already formatted
# live server: uvicorn app.main:app --port 8000
#   /api/v1/health 200, /docs 200, /openapi.json 25 paths v0.1.0,
#   /api/v1/sync/status 401 without token (envelope verified)
```

## Tests

Total **157 passed** (3 A1 + 14 A2 kept, 140 new A3 tests).

- `test_contracts_a3.py` (121): every one of the 56 contract schemas has a
  canonical example; each example validates and round-trips with **strict
  key-set equality** (schema drift fails the suite); JSON schema generation
  for all 56; `HealthRecordCreateRequest` carries no `user_id` while the
  service-level `HealthRecordCreate` does; `ProfileUpdate` requires ≥ 1
  field but accepts explicit null; email/code pattern rejection;
  `SyncUploadRequest` rejects 501-record batches; `token_type` defaults to
  `bearer`; the 9 error codes are stable snake_case.
- `test_openapi_a3.py` (9): `/openapi.json` contains exactly the 25 frozen
  paths (no undocumented v1 paths can appear); protected operations declare
  `BearerToken` security and public ones do not; every business operation has
  summary/description/operationId/tags plus 422/501 (and 401 when protected);
  core schemas registered; every `$ref` resolves; info/version/tags complete.
- `test_errors_a3.py` (10): 404/422/401/501 envelopes with machine code,
  human message, `request_id` matching `X-Request-ID`; validation `details`
  carry dotted field paths; client request id echoed, generated when absent,
  truncated at 128 chars; success responses carry the header; unhandled 500
  formats as `internal_error` (separate app, `raise_server_exceptions=False`);
  wrong method returns 405; envelope top-level key is always `error`.

## Problems

1. Missing envelope wrapper: `_envelope()` initially serialized
   `ApiErrorBody` directly, so error bodies were flat (`{"code": ...}`)
   instead of `{"error": {...}}`; the A3 tests caught it (7 failures).
   Fix: wrap in `ApiError(error=...)` before dumping.
2. Schema definition order: `HealthRecordListResponse` was inserted before
   `HealthRecordRead` (NameError at import). Fix: moved it after its
   dependency.
3. Shell integration could not capture non-zero exits (ruff failures
   returned stale terminal scrollback). Fix: redirected outputs to files
   outside the repo (`ruff_a3.txt`, `pytest_a3.txt`) and read them, and
   checked `$LASTEXITCODE`.
4. Ruff: 18 E501 long lines in new schemas/routes, I001 import order,
   1 unused import, 1 unused param noqa, snake_case regex in a test rejected
   single-word codes. Fix: wrapped `Field(...)` descriptions, `ruff check
   --fix`, `ruff format`, corrected the regex to `[a-z][a-z0-9]*(_[a-z0-9]+)*`.
5. A stray non-English word slipped into ADR-0003 prose; fixed before
   completion.

## Remaining warnings

- All business endpoints intentionally answer `501 not_implemented`
  (and `401` without a token) until implementation tasks land — documented
  in `docs/api/openapi-notes.md` and ADR-0004.
- FastAPI may still render its default validation schema for 422 inside
  `openapi.json` on some versions; the runtime body is always the custom
  `ApiError` envelope (tested). Noted in openapi-notes.
- `email-validator` is not installed (offline wheel environment), so emails
  use a regex `pattern` instead of `format: email` — visible in the schema
  and documented.
- 405 responses use the same envelope with `code = method_not_allowed`
  (verified live with `POST /api/v1/health` and asserted by
  `test_wrong_method_returns_405`).
- Helper outputs `ruff_a3.txt`, `fmt_a3.txt`, `pytest_a3.txt` were written
  to `C:\Users\Salar_vljd\Desktop\1\` (outside the repo) and removed after
  the run.

## Success-condition checklist

1. Versioned APIs under `/api/v1/` with all listed contract areas
   (auth, profile, health, devices, sync, analytics, AI, reports) — done
   (29 operations, 25 paths).
2. Pydantic schema for every public request/response; no database models
   returned — done (56 schemas, `model_config from_attributes` only used
   server-side; tests enforce coverage).
3. One consistent error format with machine code, human message, request id
   — done (ADR-0001, 10 tests).
4. No identity from request bodies — done (ADR-0002, negative test).
5. Complete OpenAPI (`/docs`, `/openapi.json`, tags, security, error
   responses) — done (verified live, 9 tests).
6. Local-first boundaries documented (what stays local / sent / why /
   stored) — done (`mobile-contract.md` §4, `sync.md`, ADR-0003).
7. All 8 required docs plus `mobile-contract.md` — done (8 files).
8. ADRs for important decisions — done (5 ADRs).
9. Schema/serialization tests added — done (140 new tests; suite 157 green).
10. `pytest` + `ruff check` + `ruff format --check` green — done
    (157 passed; All checks passed!; 55 files already formatted).
