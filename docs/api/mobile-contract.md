# Mobile Contract — Test-P1 Backend v1

**Primary contract for the Android and iOS apps.** Read this file first; it
tells you exactly what requests the app must implement and what responses it
must parse. Shapes were frozen in Task A3; every operation was implemented
across Tasks A4–A10 and the contract is now complete.

- Detailed per-domain references: `docs/api/auth.md`, `docs/api/profile.md`,
  `docs/api/health.md`, `docs/api/sync.md`, `docs/api/analytics.md`,
  `docs/api/ai.md`, `docs/api/reports.md`.
- Machine-readable spec: `GET /openapi.json` (Swagger UI at `/docs`).
- Canonical example payloads (validated by tests):
  `backend/tests/contract_examples.py`.
- Backend freeze record: `docs/engineering/backend-freeze.md`.

> **Implementation status:** **all 34 operations are implemented and
> frozen** — auth (Task A4), profile (A5), health records (A6), sync (A7),
> analytics (A8), AI (A9), devices/sources and reports (A10). No endpoint
> declares or returns `501 not_implemented` anymore. Build the app against
> the shapes below — they will not change (additive-only v1).

## 1. Transport

- Base URL: `https://<host>/api/v1` (local dev: `http://127.0.0.1:8000/api/v1`).
- JSON only, UTF-8. Timestamps: ISO 8601 UTC (`2026-10-03T10:30:00Z`).
  Calendar dates: `YYYY-MM-DD`.
- Headers:

| Header            | When                          | Value                              |
| ----------------- | ----------------------------- | ---------------------------------- |
| `Content-Type`    | every request with a body     | `application/json`                 |
| `Authorization`   | every protected call          | `Bearer <access_token>`            |
| `X-Request-ID`    | optional, recommended         | your correlation id (max 128 chars); echoed back on every response |

- Server ids are integers (`user_id`, `record_id`, `device_id`,
  `report_id`, `conversation_id`). Never put `user_id` in a request body —
  identity comes only from the token (ADR-0002).

## 2. Authentication (summary)

```text
POST /auth/signup         → 201 (6-digit code sent to the given identifier)
POST /auth/verify         → 200 SessionResponse   (identifier + code → session)
POST /auth/verify/resend  → 200 VerificationChallenge (code not received yet)
POST /auth/login          → 200 SessionResponse   (email/phone + password)
POST /auth/social         → 200 SessionResponse   (Google/Apple id token)
... protected calls with Bearer access token ...
POST /auth/refresh        → 200 TokenResponse     (on 401; rotate tokens)
POST /auth/logout         → 200 OkResponse
POST /auth/password/change → 200 OkResponse
... authenticated calls with Bearer access token ...
GET  /profile              → 200 ProfileRead (full account + profile)
PATCH /profile             → 200 ProfileRead (partial update; only sent fields change)
PUT  /profile              → 200 ProfileRead (same semantics as PATCH, PUT alias)
```

- Send **exactly one** of `email`/`phone` (+ `password` where applicable);
  both or neither is `422`. Phone is E.164-style (`+989121234567`).
- Verification codes: 6 digits, valid 5 minutes, one-time, previous code dies
  on resend, 5 wrong attempts lock it, 60 s resend cooldown.
- Store both tokens in Keystore/Keychain; rotate the refresh token on every
  refresh; a refresh that returns `401` means re-login.
- On any protected `401`: refresh **once**, replay the original request;
  if the refresh fails → login screen.
- Social sign-in sends only the provider `id_token`; the server validates it.
  A `409` there means "an account with this email already exists — use the
  password"; the app must not retry.
- Repeated attempts answer `429 rate_limited` (login/signup/resend/verify/
  social); respect the "Try again in N seconds" message.
- Full details and examples: `docs/api/auth.md`; security design:
  `docs/security/authentication.md`.

## 3. Error handling (one format, always)

Every failing response — regardless of status — has this envelope:

```json
{
  "error": {
    "code": "validation_error",
    "message": "Request validation failed.",
    "request_id": "4f7b1c9a0d2e4f56",
    "details": [{"field": "email", "message": "String should match pattern ...",
                 "type": "string_pattern_mismatch"}]
  }
}
```

- `code` — machine-readable; branch your logic on this, never on `message`.
- `message` — human-readable English; safe to log (not for translation keys).
- `request_id` — equals the `X-Request-ID` response header; show/report it in
  bug reports. May be absent only if the middleware did not run.
- `details` — present on `validation_error` only; `field` is a dotted path
  (e.g. `records.0.unit`).

| `code`               | HTTP | Meaning / client action                                  |
| --------------------- | ---- | -------------------------------------------------------- |
| `validation_error`    | 422  | Fix the request; read `details[].field`                  |
| `unauthorized`        | 401  | Refresh once, then re-login                               |
| `forbidden`           | 403  | Authenticated but not allowed — do not retry              |
| `not_found`           | 404  | Resource gone/foreign — remove or refresh local state     |
| `method_not_allowed`  | 405  | App bug — do not retry                                    |
| `conflict`            | 409  | Duplicate/already exists — refetch                        |
| `rate_limited`        | 429  | Back off (message says how long) and retry later          |
| `internal_error`      | 500  | Retry with backoff; report `request_id`                   |
| `not_implemented`     | 501  | **Retired (Task A10)** — no endpoint returns it anymore   |

Retries: only for `429`/`500`/network errors; use exponential backoff; never
retry a non-idempotent POST blindly (upload is safe — it is idempotent by
`client_id`).

## 4. Local-first architecture — what lives where

The backend does **not** store a permanent copy of every raw health record.
The server supports only the explicitly defined operations below (ADR-0003).

| Data                                | Stays local (device)              | Sent to backend                                   | Why                                                        | What the backend stores                          |
| ----------------------------------- | --------------------------------- | -------------------------------------------------- | ---------------------------------------------------------- | ------------------------------------------------ |
| Full raw measurement history        | ✅ source of truth                | ❌ never in bulk                                   | privacy, offline-first, storage cost                       | nothing (only the selected rows below)           |
| Records the app explicitly uploads  | ✅ copy                           | `POST /sync/upload` batches, `POST /health/records` | cross-device access; feeding readiness/AI/reports          | `health_records` rows for that user              |
| Manual entries / vendor imports     | ✅                                | via upload when the user enables backup            | backup & continuity                                        | same `health_records` rows                       |
| Sync cursors / watermarks           | ✅ persisted after each call      | `since` query + `next_cursor` responses            | incremental download continues across sessions             | `sync_states` (one row per user+source)          |
| Account, profile, locale/timezone   | session copy                      | auth + profile endpoints                           | identity, cross-device consistency                         | `users`, `user_profiles`, `sessions`             |
| Device registry                     | ✅ device id after registration   | `POST /devices`, `GET /devices/{id}/status`        | status display, per-device provenance                      | `devices`                                        |
| Readiness / trends / summaries      | ✅ cache for offline              | read-only queries                                  | heavy aggregation; consistent numbers across devices       | `readiness_results` (+ computed on demand)       |
| AI conversations                    | local echo of user messages       | `POST /ai/messages` with explicit `context.include`| model needs server-side context; history follows account   | `conversations`, `chat_messages`                 |
| Reports                             | ✅ copy once fetched              | `POST /reports`, `GET /reports/{id}`               | generation is expensive; shareable across devices          | `reports`                                        |

Non-negotiable app rules:

1. Daily use (log, chart, history, trends from cache) must work **offline**.
2. Upload is deliberate and bounded (≤ `max_batch_size` = 500 per batch,
   only records not yet acknowledged).
3. The model never sees health data unless `context.include` lists it.
4. Deleting the account deletes everything the server stores (future task).

## 5. Endpoint catalog (all 34 operations)

`Auth` column: 🔓 public, 🔒 requires `Authorization`. Status: ✅ live for
every operation (Tasks A4–A10; nothing returns `501` anymore).
**29 paths / 34 operations** — 2 system + 8 auth + 3 profile + 3 records +
5 devices + 3 sync + 3 analytics + 4 ai + 3 reports:

| #  | Method + path                        | Auth | Status | Purpose / contract |
| -- | ------------------------------------ | ---- | ------ | ------------------ |
| 1  | `GET  /health`                       | 🔓 | ✅ | Liveness → `HealthResponse` |
| 2  | `GET  /ready`                        | 🔓 | ✅ | Readiness incl. DB → `ReadyResponse` |
| 3  | `POST /auth/signup`                  | 🔓 | ✅ | Create account, send code → 201 `SignupResponse` |
| 4  | `POST /auth/verify`                  | 🔓 | ✅ | Confirm code → 200 `SessionResponse` |
| 5  | `POST /auth/verify/resend`           | 🔓 | ✅ | Fresh code (invalidates old) → 200 `VerificationChallenge` |
| 6  | `POST /auth/login`                   | 🔓 | ✅ | Email/phone + password → 200 `SessionResponse` |
| 7  | `POST /auth/social`                  | 🔓 | ✅ | Google/Apple id token → 200 `SessionResponse` |
| 8  | `POST /auth/refresh`                 | 🔓 | ✅ | Rotate tokens → 200 `TokenResponse` |
| 9  | `POST /auth/logout`                  | 🔒 | ✅ | Revoke session → 200 `OkResponse` |
| 10 | `POST /auth/password/change`         | 🔒 | ✅ | Change password → 200 `OkResponse` |
| 11 | `GET  /profile`                      | 🔒 | ✅ | My profile → 200 `ProfileRead` (provisions an empty row on first read) |
| 12 | `PATCH /profile`, `PUT /profile`      | 🔒 | ✅ | Partial update (same semantics on both verbs) → 200 `ProfileRead` |
| 13 | `GET  /health/records`                | 🔒 | ✅ | Filter (metric/source/device/date) + page → 200 `HealthRecordListResponse` |
| 14 | `POST /health/records`                | 🔒 | ✅ | Create one record → 201 `HealthRecordRead` (200 on idempotent re-post) |
| 15 | `GET  /health/records/{record_id}`    | 🔒 | ✅ | Fetch one → 200 `HealthRecordRead` |
| 16 | `POST /devices`                      | 🔒 | ✅ | Register device (idempotent per `external_id`) → 201 `DeviceRead` (200 on replay; `409` on conflict) |
| 17 | `GET  /devices`                      | 🔒 | ✅ | My devices + page → 200 `DeviceListResponse` |
| 18 | `GET  /devices/sources`              | 🔒 | ✅ | Health sources → 200 `HealthSourceListResponse` |
| 19 | `GET  /devices/{device_id}`          | 🔒 | ✅ | One device → 200 `DeviceRead` (`404` if foreign/unknown) |
| 20 | `GET  /devices/{device_id}/status`   | 🔒 | ✅ | Sync status enum → 200 `DeviceStatusResponse` |
| 21 | `GET  /sync/status`                  | 🔒 | ✅ | Upload watermarks + limits → 200 `SyncStatusResponse` |
| 22 | `POST /sync/upload`                  | 🔒 | ✅ | Idempotent batch → 200 `SyncUploadResponse` (accepted/duplicates/rejected/failed) |
| 23 | `GET  /sync/changes`                 | 🔒 | ✅ | Incremental pull → 200 `SyncChangesResponse` |
| 24 | `GET  /analytics/readiness/latest`   | 🔒 | ✅ | Readiness → 200 `ReadinessResultRead` (`score: null` + `insufficient_data` when history is thin; 404 only when the account stored nothing) |
| 25 | `GET  /analytics/trends`             | 🔒 | ✅ | Bucketed aggregates (+ coverage/trend/baseline) → 200 `TrendsResponse` |
| 26 | `GET  /analytics/summary`            | 🔒 | ✅ | Window summary per metric → 200 `SummaryResponse` |
| 27 | `GET  /ai/status`                    | 🔒 | ✅ | Capability probe → 200 `AiStatusResponse` |
| 28 | `POST /ai/context`                   | 🔒 | ✅ | Controlled context (allow-listed `include`) → 200 `AIContextResponse` |
| 29 | `POST /ai/analysis`                  | 🔒 | ✅ | Deterministic numeric analysis → 200 `AIAnalysisResult` (`404` unknown conversation) |
| 30 | `POST /ai/messages`                  | 🔒 | ✅ | Send message → 200 `AIChatResponse` (`404` unknown conversation, `429` daily quota) |
| 31 | `POST /reports`                      | 🔒 | ✅ | Request report (generated synchronously) → 202 `ReportMetadata` (`status: "ready"`) |
| 32 | `GET  /reports`                      | 🔒 | ✅ | Metadata list + page → 200 `ReportListResponse` |
| 33 | `GET  /reports/{report_id}`          | 🔒 | ✅ | Status + content → 200 `ReportRead` (`404` if foreign/unknown) |

Common error responses are declared in OpenAPI for every operation: `422`
everywhere, `401` on 🔒 operations, plus `404` where an id is addressed, `409`
on signup/social/resend/device registration, `429` on every `/auth` operation
that accepts credentials or sends/verifies a code (signup, verify, resend,
login, social — not refresh/logout/password-change) and on `/ai/messages`.
Declared per domain: profile/records/sync/analytics `401`/`422` (+ `404` on
single-record fetch and missing readiness), AI `401`/`422` (+ `404`, `429`),
devices `401`/`422` (+ `404`, `409`), reports `401`/`422` (+ `404`).
`501` is not declared by any operation (Task A10 retired it).

## 6. Conventions you must implement

**Pagination (list endpoints).** `limit` (1–500) + `offset` (≥ 0) in,
`page: {limit, offset, has_more, total}` out. Loop while `has_more` is true.
`total` may be `null` when counting is expensive — do not require it.

**Sync pagination.** Cursor-based only: opaque `since` / `next_cursor` +
`has_more` (see `docs/api/sync.md`). Never mix the two styles.

**Filtering and ranges.** `metric_type`, `source_key`, `device_id` are exact
filters; `start`/`end` are ISO 8601; `start` inclusive, `end` exclusive for
summaries and inclusive for record lists (noted per endpoint).

**Idempotency.** Upload: `client_id` (batch) + `client_record_id` (row).
Device registration: same `external_id` returns the same device (200 replay).
Report request: same `key` regenerates the existing report.

**Open objects.** `payload` / `extra` JSON fields are open — always tolerate
unknown keys (server adds fields additively).

**Enums to switch on.** error `code` (§3), `VerificationChallenge.channel`,
`SocialLoginRequest.provider`, `DeviceStatusResponse.status`
(`unknown`/`never_synced`/`synced`/`stale`/`error`), `SyncChangeItem.op`,
`SyncRejectedItem.code`, `ReportMetadata.status`
(`pending`/`running`/`ready`/`failed`), `AiMessageResponse.finish_reason`,
`SignupResponse.status`.

## 7. Canonical payload reference

Full request/response examples for every schema live in
`backend/tests/contract_examples.py` (86 canonical examples; the test suite
fails if a schema and its example drift). Per-domain walkthroughs with the
same examples:

| Domain    | File                        | Key schemas |
| --------- | --------------------------- | ----------- |
| Auth      | `docs/api/auth.md`          | `SignupRequest`, `VerifyRequest`, `ResendCodeRequest`, `LoginRequest`, `SocialLoginRequest`, `SessionResponse`, `TokenResponse`, `VerificationChallenge`, `PasswordChangeRequest` |
| Profile   | `docs/api/profile.md`               | `ProfileRead`, `ProfileUpdate` |
| Health    | `docs/api/health.md`        | `HealthRecordCreateRequest`, `HealthRecordRead`, `HealthRecordListResponse`, `DeviceRegisterRequest`, `DeviceRead`, `DeviceStatusResponse`, `DeviceListResponse`, `HealthSourceRef`, `HealthSourceListResponse` |
| Sync      | `docs/api/sync.md`          | `SyncStatusResponse`, `SyncUploadRequest/Response`, `SyncChangesResponse` |
| Analytics | `docs/api/analytics.md`     | `ReadinessResultRead`, `TrendsResponse`, `SummaryResponse` |
| AI        | `docs/api/ai.md`            | `AiStatusResponse`, `AiMessageRequest/Response`, `AIChatRequest/Response`, `HealthContext`, `AINumber`, `AIGeneratedContent` (A9: context/analysis; no model is named) |
| Reports   | `docs/api/reports.md`       | `ReportRequest`, `ReportMetadata`, `ReportRead`, `ReportListResponse` |
| Errors    | §3 above                    | `ApiError`, `ApiErrorBody`, `ErrorDetail` |

## 8. What the app must implement (acceptance checklist)

- [ ] Signup (email **or** phone) → verify → login → refresh → logout flow with
      secure token storage and single-refresh retry on `401`.
- [ ] "Resend code" affordance honoring the 60 s cooldown, and 5-minute code
      entry (offer a resend when the code expires).
- [ ] Google/Apple sign-in: send only the provider `id_token`; handle `409`
      (existing password account) by prompting for the password.
- [ ] Profile read + PATCH/PUT (partial semantics on both; at least one field
      required; `null` clears; height/weight always travel as value+unit).
- [ ] Record list with `metric_type` + `source_key` + `device_id` +
      `start`/`end` filters and `limit`/`offset` paging; single-record fetch
      with `404` handling.
- [ ] Manual record creation without any `user_id` field; idempotent re-posts
      return the stored row with 200.
- [ ] Device registration once per install (idempotent `external_id`), the
      sources list, and the status screen using the five-state enum; `404`
      for foreign ids, `409` for registration conflicts.
- [ ] Sync worker: status → bounded upload → cursor loop download, fully
      usable offline in between.
- [ ] Readiness/trends/summary screens with empty states (`404`, empty lists).
- [ ] AI entry gated on `GET /ai/status.available`; `context.include`
      allow-list respected; analysis/chat replies validated and stored;
      limits enforced client-side (see `docs/api/ai.md` + contract doc 7).
- [ ] Report request → fetch → render Markdown + structured payload (charts
      from `metrics[].chart`, limitations must be visible); re-request with
      the same `key` to regenerate; handle `404` and `422` (unknown key or
      bad window).
- [ ] One error parser for the §3 envelope used everywhere; `request_id`
      attached to bug reports; retry policy limited to `429/500`.

## 9. Stability guarantees

- v1 is **additive-only**: fields may be added, not renamed/retyped; enums
  gain values, not lose them — so switch statements must have a default arm.
- Response objects may contain keys you do not yet know (open `payload`
  objects excepted above) — parse leniently.
- The frozen path/method list is asserted in
  `backend/tests/test_openapi_a3.py`; any change there is a reviewed contract
  change announced to both app teams.
- The backend is frozen for v1 (Task A10): see
  `docs/engineering/backend-freeze.md` for the freeze record and
  `docs/engineering/task-a10-final-report.md` for the final review.
- Questions/disputes: this file wins over Swagger annotations; Swagger wins
  over code comments; code wins only after this file is updated.