# Authentication API — `/api/v1/auth` (Task A4)

Contract reference for the Android/iOS apps. Overview and error handling:
`docs/api/mobile-contract.md`. Schemas: `backend/app/schemas/auth.py`.
Security design and rationale: `docs/security/authentication.md`.

**Status:** behavior implemented in Task A4; shapes frozen in Task A3 and
unchanged (additive-only v1). `GET/PATCH/PUT /profile` is implemented in
Task A5 — see `docs/api/profile.md`.

## Flow

```text
signup (email or phone)  →  (6-digit code sent to that identifier)
    →  verify  →  SessionResponse
existing user:  login (email/phone + password)  →  SessionResponse
social:         POST /auth/social  (Google/Apple id token)  →  SessionResponse
no code yet:    POST /auth/verify/resend  →  VerificationChallenge
access token expired:  refresh  →  TokenResponse  (rotate refresh token)
logout:  POST /auth/logout  (revokes the session behind the access token)
password:  POST /auth/password/change  (revokes all other sessions)
```

Identifiers: every auth request carries **exactly one** of `email` or `phone`
— both or neither is `422 validation_error`. `phone` is E.164-style
(`^\+?[1-9]\d{6,14}$`); emails are matched case-insensitively.

Verification codes: 6 digits, valid **5 minutes**
(`verification.expires_in_seconds` = 300), one-time use, the previous code is
invalidated on resend, **5 wrong attempts** lock a code, and resends have a
**60 s cooldown**. Details: `docs/security/authentication.md`.

Tokens:

- `access_token` — send as `Authorization: Bearer <token>` on every protected
  call; lifetime `expires_in` seconds (900). Format
  `<user_id>.<session_id>.<exp_unix>.<hmac_signature>` (stateless; the server
  validates signature and expiry, not a database lookup).
- `refresh_token` — opaque, sent only in the refresh request body; lifetime
  `refresh_expires_in` seconds (2592000). Store both in platform secure
  storage (Keystore/Keychain). Rotate on every refresh; a replayed refresh
  token is rejected with `401` — treat it as a revoked session and re-login.

Rate limits (sliding window, keyed per identifier): login 10 / 15 min (reset
after a success), signup 5 / hour, code resend 5 / hour, code verify 20 / hour,
social login 10 / 15 min. Exceeding one answers `429 rate_limited`.

## Endpoints

### POST `/api/v1/auth/signup` — 201

Creates an unverified account and sends a 6-digit code to the given
identifier (email → email, phone → SMS). The code is **never** returned in the
response. Public.

Request (`SignupRequest`):

```json
{"email": "sara@example.com", "password": "correct-horse", "display_name": "Sara"}
```

```json
{"phone": "+989121234567", "password": "correct-horse"}
```

- `email`: pattern `^[^@\s]+@[^@\s]+\.[^@\s]+$`, max 320. XOR `phone`.
- `phone`: pattern `^\+?[1-9]\d{6,14}$`, max 32. XOR `email`.
- `password`: 8–128 chars. `display_name`: optional, max 120.

Response 201 (`SignupResponse`):

```json
{
  "status": "pending_verification",
  "user": {"id": 7, "email": "sara@example.com", "phone": null, "display_name": "Sara"},
  "verification": {"channel": "email", "target": "sara@example.com", "expires_in_seconds": 300}
}
```

Errors: `409 conflict` (email/phone already registered), `429 rate_limited`
(signup cap), `422 validation_error`.

### POST `/api/v1/auth/verify` — 200

Consumes the 6-digit code; on success the session starts (acts as first
login). Public.

Request (`VerifyRequest`): `{"email": "sara@example.com", "code": "482913"}`
(`code` must match `^\d{6}$`; use `phone` instead of `email` for SMS accounts).

Response 200 (`SessionResponse`):

```json
{
  "user": {"id": 7, "email": "sara@example.com", "phone": null, "display_name": "Sara"},
  "tokens": {
    "access_token": "7.12.1793280000.9rQ0mS3nPq8sJ7vX2wYb1cZa",
    "refresh_token": "Gqf3n0Yq1sVb7TzKd8Rm4Lx2Aq9Wh5Ep0Zu6Io3Nt1Cy4Bv7Ms2Dk5Jg8Fr3Qp0",
    "token_type": "bearer",
    "expires_in": 900,
    "refresh_expires_in": 2592000
  }
}
```

Errors: `401 unauthorized` (wrong, expired, already-used, or locked-out code —
one message, no signal which), `429 rate_limited` (5 wrong attempts on the
code, or the hourly verify cap), `422` (bad code format / identifier).

### POST `/api/v1/auth/verify/resend` — 200

Issues a fresh code for a **pending** (unverified) account and invalidates the
previous one. Public.

Request (`ResendCodeRequest`): `{"email": "sara@example.com"}` (or `phone`).
Response 200 (`VerificationChallenge`) — same object as `signup.verification`:

```json
{"channel": "email", "target": "sara@example.com", "expires_in_seconds": 300}
```

Errors: `429 rate_limited` (60 s cooldown not elapsed, or the 5/hour resend
cap), `404 not_found` (no pending account for the identifier),
`409 conflict` (account already verified), `422`.

### POST `/api/v1/auth/login` — 200

Request (`LoginRequest`): `{"email": "sara@example.com", "password": "correct-horse"}`
(or `phone` + `password`). Response 200: `SessionResponse` (same shape as
verify).

Errors: `401 unauthorized` (unknown identifier, wrong password, or an
unverified account — the message says so only for the unverified case),
`429 rate_limited` (login cap), `422`.

### POST `/api/v1/auth/social` — 200

Signs in with a Google/Apple **id token**. The server validates the token
(signature, issuer, audience, expiry, subject) before trusting any claim.
Public.

Request (`SocialLoginRequest`):

```json
{"provider": "google", "id_token": "<provider id token>"}
```

- `provider`: `"google"` or `"apple"` only (`422` otherwise).
- `id_token`: 1–8192 chars; sent in the body, never in a URL.

Response 200: `SessionResponse` — a verified account is created on first use
and the **same** user is returned on every later sign-in with that identity.

Errors:

- `401 unauthorized` — validation failed (bad signature, wrong issuer/
  audience, expired, missing subject).
- `409 conflict` — the verified email matches an existing password account.
  The server **refuses to auto-link**; the user must sign in with the
  password (this is the anti-takeover rule in
  `docs/security/authentication.md` §6).
- `429 rate_limited` (social login cap), `422`.

### POST `/api/v1/auth/refresh` — 200

Public. Request (`RefreshRequest`): `{"refresh_token": "Gqf3n0Yq..."}`.
Response 200 (`TokenResponse`):

```json
{
  "access_token": "7.13.1793280900.1aB2cD3eF4gH5iJ6kL7mN8oP",
  "refresh_token": "Xh2Kq9Vm4Bd7Ts1Yw6Zn3La8Cr5Ep0Iu4Ow2Gy7Mb9Nf1Qj6Rd3Vk8Sl5Ho0Tz",
  "token_type": "bearer",
  "expires_in": 900,
  "refresh_expires_in": 2592000
}
```

Errors: `401 unauthorized` (invalid, expired, revoked, or already-used
token), `422`. Client rule: on `401` from any protected call → try one
refresh; if the refresh fails → return to login.

### POST `/api/v1/auth/logout` — 200

Requires `Authorization`. Revokes the **session behind the presented access
token** (so its refresh token stops working immediately); idempotent — calling
it again still answers `200`. Response (`OkResponse`):
`{"status": "ok", "message": "Session revoked."}`.
Errors: `401` (missing/invalid token). Security: a leaked refresh token is
useless after logout because rotation and revocation are checked on every
refresh.

### POST `/api/v1/auth/password/change` — 200

Requires `Authorization`.

Request (`PasswordChangeRequest`):

```json
{"current_password": "correct-horse", "new_password": "even-better-password"}
```

Response 200: `OkResponse` (`{"status": "ok", "message": "Password updated."}`).
The server re-hashes the new password and revokes **every other session** of
that user; the caller's own session keeps working.
Errors: `401 unauthorized` (not authenticated, or the current password is
incorrect), `422` (new password shorter than 8 chars).

## Profile (implemented in Task A5 — no more `501` here)

### GET `/api/v1/profile` — 200

Requires `Authorization`. Returns the authenticated user's account plus
profile fields (never anyone else's — identity from token only). The row is
provisioned empty on first read.

Response (`ProfileRead`):

```json
{
  "user_id": 7,
  "email": "sara@example.com",
  "phone": null,
  "name": "Sara",
  "display_name": "Sara",
  "age": 34,
  "gender": "female",
  "height": 168.0,
  "height_unit": "cm",
  "weight": 62.5,
  "weight_unit": "kg",
  "locale": "fa-IR",
  "timezone": "Asia/Tehran",
  "created_at": "2026-10-03T10:30:00Z",
  "updated_at": "2026-10-03T10:30:00Z"
}
```

`name` is the profile-facing name; `display_name` its frozen A3 alias — both
always identical (ADR-0009).

Errors: `401`.

### PATCH `/api/v1/profile` — 200, and PUT `/api/v1/profile` — 200

Requires `Authorization`. Partial update on **both** verbs (identical
semantics): only fields present in the body change; an explicit `null` clears
a field; at least one field is required (otherwise `422`).

Request (`ProfileUpdate`) — send only what changes:

```json
{"display_name": "Sara", "age": 34, "weight": 62.5, "weight_unit": "kg"}
```

- `display_name`/`name`: the same field (1–120 chars). `locale`: BCP-47 tag,
  max 16 (e.g. `fa-IR`). `timezone`: IANA name, max 64 (e.g. `Asia/Tehran`).
- `age`: 0–130. `gender`: `female`/`male`/`other`/`prefer_not_to_say`.
- Height/weight travel as value+unit (`cm`/`m`/`in`, `kg`/`lb`) and are
  range-checked against their unit (physically-impossible only).

Response 200: the updated `ProfileRead`.
Errors: `401`, `422` (empty body or out-of-range values).

Full profile reference (units, ranges, name alias, auditability, canonical
metric helpers): `docs/api/profile.md`.

## Security rules

- Identity comes only from the `Authorization` header (ADR-0002); no auth
  request or response carries a `user_id` supplied by the client.
- Codes, passwords, and tokens never appear in URLs — bodies only, and never
  in a response body.
- Passwords are stored as scrypt hashes and codes as HMAC hashes; refresh
  tokens are stored only as SHA-256 digests
  (`docs/security/authentication.md`).
- Errors never reveal whether an identifier exists beyond the documented `409`
  (unknown identifier and wrong password return the **same** `401` message, and
  the login path spends the same CPU time on both).
- Verification codes are one-time, expire in 5 minutes, lock after 5 wrong
  attempts, and the previous code dies the moment a new one is issued.
- Social identities are validated server-side and never auto-linked to an
  existing password account (`409` instead) — no account takeover by email.
- Rate limits (login/signup/resend/verify/social) answer `429 rate_limited`
  with a "Try again in N seconds" message; the in-process limiter is a
  single-instance implementation with a swap-in seam for shared stores.

## Verification

Every rule above is asserted by the A4 test suite:
`backend/tests/test_auth_a4.py`, `test_auth_otp_a4.py`,
`test_auth_social_a4.py`, `test_auth_ratelimit_a4.py` (see
`docs/engineering/task-a4-report.md`).
