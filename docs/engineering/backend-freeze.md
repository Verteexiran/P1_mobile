# Backend Freeze — Test-P1 v1 (Task A10)

**Status:** frozen — 2026-10-04. Environment: Windows 11, VS Code terminal
(PowerShell), Python 3.13 venv at `backend/.venv`.

The FastAPI health backend is complete and frozen for the Android/iOS teams.
Every operation in the v1 contract is implemented; from this point the
backend is **read-only for contract purposes**: additive-only changes, each
one a reviewed task (ADR-0004).

## 1. What is frozen

| Artifact | Location | State |
| -------- | -------- | ----- |
| Mobile contract (authoritative) | `docs/api/mobile-contract.md` | 29 paths / 34 operations, all implemented |
| Machine-readable spec | `GET /openapi.json` (`/docs`) | generated at runtime; `501` nowhere |
| Frozen path/method list | `backend/tests/test_openapi_a3.py` (`CONTRACT_PATHS`) | asserted by the suite |
| Canonical examples | `backend/tests/contract_examples.py` (86 examples) | strict key-set equality tests |
| Error envelope | `backend/app/core/errors.py` + ADR-0001 | one envelope everywhere |
| Database schema | alembic head `a8b7c6d5e4f3` | 6 revisions, single head, no pending |
| Domain model docs | `docs/domain/*.md`, ADRs 0001–0009 | accepted |

## 2. Freeze gate (Task A10 final run)

| Check | Command | Result |
| ----- | ------- | ------ |
| Tests | `pytest` | **614 passed** (0 failed/skipped), up from 571 at A9 |
| Lint | `ruff check app tests` | clean |
| Format | `ruff format --check app tests` | clean (87 files) |
| Migrations | `alembic current` / `alembic heads` | at head `a8b7c6d5e4f3`, single head |
| OpenAPI | `test_openapi_a3.py` | all 27 assertions green; no operation declares `501` |

## 3. Implementation map (who implements what)

| Domain | Task | Router | Service |
| ------ | ---- | ------ | ------- |
| System probes | A1 | `api/health.py` | — |
| Auth | A4 | `api/auth.py` | `services/auth_service.py` |
| Profile | A5 | `api/profile.py` | `services/profile_service.py` |
| Health records | A6 | `api/records.py` | `services/health_record_service.py` |
| Devices + sources | A10 | `api/devices.py` | `services/device_service.py` |
| Sync | A7 | `api/sync.py` | `services/sync_service.py` |
| Analytics | A8 | `api/analytics.py` | `services/analytics_service.py` |
| AI contract | A9 | `api/ai.py` | `services/ai_service.py` |
| Reports | A10 | `api/reports.py` | `services/report_service.py` |

## 4. Change policy after the freeze

1. **No silent contract changes.** v1 is additive-only: new optional fields
   and new enum values are allowed; renames/retypes/removals require `/api/v2`.
2. **Any code change runs the gate:** `pytest`, `ruff check .`,
   `ruff format --check .`, `alembic heads` (must stay single-head).
3. **Contract changes** must update, in the same commit:
   `test_openapi_a3.py` `CONTRACT_PATHS`, `contract_examples.py`, this file's
   counts, and `docs/api/mobile-contract.md` — then be announced to both
   app teams.
4. **Algorithm changes** (analytics, readiness, reports) are version bumps in
   `analytics_config.py` / `report_service.py`, never silent
   re-interpretations of stored results.
5. **Security-relevant changes** re-run the review in
   `docs/engineering/task-a10-final-report.md` §Security review.

## 5. What the mobile teams can rely on

- Response shapes in `docs/api/mobile-contract.md` will not change
  (additive-only); parse leniently and keep default arms on every enum.
- Identity always comes from the bearer token; no request body carries
  `user_id`.
- Every failure is the §3 `ApiError` envelope; branch on `code`.
- Numbers served by `/analytics/*` and embedded in reports come from one
  deterministic, versioned engine — the same input yields the same output on
  every device.
- The backend stores only what §4 of the contract enumerates (local-first,
  ADR-0003).
