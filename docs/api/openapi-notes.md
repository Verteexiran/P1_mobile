# OpenAPI Notes — Test-P1 Backend v1 (Task A3 contracts; every domain live: auth, profile, records, devices, sync, analytics, ai, reports)

How the API documentation is generated, where it lives, and how to change it
without breaking the frozen mobile contract.

## Where to read the API

| URL                | What it shows                              |
| ------------------ | ------------------------------------------ |
| `GET /openapi.json`| The machine-readable OpenAPI 3.1 document  |
| `/docs`            | Swagger UI (interactive)                   |
| `/redoc`           | ReDoc rendering                            |

All three are generated at runtime by FastAPI from the decorators and Pydantic
schemas — there is no hand-written spec file that can drift.

## What drives the document

- **Routes** — `backend/app/api/*.py`. Every operation sets `summary`,
  `description`, `response_model`, `status_code`, `tags`, and (where relevant)
  extra `responses` (401/404/409/429).
- **Schemas** — `backend/app/schemas/*.py` only. ORM models
  (`backend/app/models/*`) are never returned directly; every payload is a
  Pydantic model.
- **Tags** — `TAGS_METADATA` in `backend/app/api/v1.py` (9 tags: system, auth,
  profile, health, devices, sync, analytics, ai, reports).
- **Title/version/description** — `create_app()` in `backend/app/main.py`;
  version comes from `Settings.app_version` (`0.1.0`).
- **Security** — one scheme, `BearerToken` (HTTP bearer), applied by
  `require_user` for protected operations in `backend/app/api/deps.py`. Public
  operations (health, ready, signup, verify, verify/resend, login, social,
  refresh) declare no security.
- **Shared error responses** — `ERROR_RESPONSES` / `PUBLIC_RESPONSES` in
  `backend/app/api/v1.py` attach `401`/`422` (all referencing the
  `ApiError` schema) via `include_router(responses=...)`. The auth router adds
  `409` (duplicate identity, already-verified resend, unsafe link) and `429`
  (rate limited) per operation — every `/auth` operation that accepts
  credentials or sends/verifies a code declares `429`; refresh, logout, and
  password change do not (Task A4). The profile router declares exactly
  `401`/`422` via its own `PROFILE_RESPONSES` (Task A5; rate limits do not
  apply to profile reads/writes). The records router declares exactly
  `401`/`422` via `HEALTH_RESPONSES` (Task A6, no rate limits), plus `404`
  on the single-record fetch. The sync router declares exactly `401`/`422`
  via `SYNC_RESPONSES` (Task A7, no rate limits). The analytics router
  declares exactly `401`/`422` via `ANALYTICS_RESPONSES` (Task A8, no rate
  limits), plus `404` on missing readiness. The AI router declares
  `401`/`422` via `AI_RESPONSES` (Task A9), plus `404` on unknown/foreign
  conversations and `429` on the daily AI quota (`/ai/messages`). The
  devices router declares `401`/`422` via `DEVICE_RESPONSES` (Task A10),
  plus `404` on foreign/unknown device ids and `409` on device-registration
  conflicts; the reports router declares `401`/`422` via `REPORT_RESPONSES`
  (Task A10), plus `404` on foreign/unknown report ids. No router declares
  `501` anymore.

## Versioning policy

- Everything lives under `/api/v1/`.
- v1 changes are **additive only**: new optional fields, new endpoints, new
  enum-safe values may appear; existing field names, types, and semantics do
  not change. Breaking changes require `/api/v2`.
- The frozen path list is asserted in `backend/tests/test_openapi_a3.py`
  (`CONTRACT_PATHS`, 29 paths / 34 operations); a new public path that is not
  added there fails the suite so contract changes are always reviewed. Task A4
  added `/auth/verify/resend` and `/auth/social`; Task A5 added the
  `PUT /profile` alias (same semantics as `PATCH`); Task A9 added
  `/ai/context` and `/ai/analysis` — all recorded there.

## Error documentation conventions

Every failing operation documents the envelope:

```json
{"error": {"code": "...", "message": "...", "request_id": "..."}}
```

- `422` always uses `code = "validation_error"` with per-field `details`.
- `401` uses `code = "unauthorized"` for bad credentials/codes/tokens; the
  `/auth` implementation deliberately returns the same message for "unknown
  identifier" and "wrong password" so the document cannot be used to
  enumerate accounts.
- `429` uses `code = "rate_limited"`; the message states how long to wait
  ("Try again in N seconds.") so the app can display a countdown.
- `501` (`code = "not_implemented"`) marked the Task A3 contract-freeze
  state. Since Task A10 no operation declares or returns it: every domain
  (auth, profile, records, devices, sync, analytics, ai, reports) is
  implemented. The code remains in the envelope vocabulary so old clients
  never meet an unknown `code` if it is ever reused.
- Full code list and client guidance: `docs/api/mobile-contract.md`,
  implementation: `backend/app/core/errors.py`.

## Known generation notes

1. **422 model** — FastAPI renders `422` from the `responses` override when
   present; at runtime the body is always produced by the custom
   `RequestValidationError` handler, so the `ApiError` envelope applies even
   where the document shows FastAPI's default validation schema.
2. **Email format** — `email-validator` is not installed (offline wheel
   environment), so emails use a regex `pattern` instead of `format: email`.
   The constraint is visible in the schema as `pattern`.
3. **501** — request/response schemas were frozen in Task A3; handler bodies
   arrived per task (A4 auth … A9 ai, A10 devices/reports). Since Task A10 no
   operation raises `not_implemented` or documents `501`. Treat `/docs`
   payloads as ground truth for what the apps must send and parse.
4. **X-Request-ID** — applied by middleware to every response, including
   errors. Unhandled 500s include the id in the body; the header is present as
   long as the middleware ran.
5. **Examples** — canonical payloads for every schema live in
   `backend/tests/contract_examples.py` and are validated strictly (exact key
   sets) by `backend/tests/test_contracts_a3.py`.

## Checklist for adding an endpoint (after Task A3)

1. Define/reuse schemas in `backend/app/schemas/`.
2. Add the route with `summary`, `description`, `response_model`, `tags`.
3. Depend on `require_user` unless the operation is intentionally public.
4. Declare the error statuses the handler can actually return — in particular
   `409` for conflicts and `429` when the endpoint is rate limited (see the
   `/auth` router for the pattern).
5. Add the path to `CONTRACT_PATHS` (and public paths to `PUBLIC_OPERATIONS`)
   in `tests/test_openapi_a3.py`.
6. Add canonical examples to `tests/contract_examples.py`.
7. Document it in `docs/api/` and link it from `docs/api/mobile-contract.md`.
8. Run `pytest`, `ruff check .`, `ruff format --check .`.
