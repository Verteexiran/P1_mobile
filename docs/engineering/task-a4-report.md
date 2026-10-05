# Task A4 Report — Backend Authentication System

Date: 2026-10-03. Environment: Windows 11, VS Code terminal (PowerShell), Python
3.13, offline wheel environment. Read first: `docs/engineering/task-a3-report.md`,
`docs/api/mobile-contract.md`, `docs/security/authentication.md`.

Goal: implement the authentication behavior behind the contracts frozen in Task
A3 — signup, email/phone OTP, password login, sessions/refresh, logout, password
change, Google/Apple social login, and rate limiting — without changing any
frozen request/response shape, and verify it end-to-end with automated API tests.

## Files created

```text
backend/app/core/security.py            scrypt passwords, HMAC OTPs,
                                        HMAC access tokens, refresh digests
backend/app/core/rate_limit.py          sliding-window RateLimiter (+ swap seam)
backend/app/services/auth_service.py    the auth business logic (signup..social)
backend/app/services/otp_providers.py   OTPDeliveryProvider interface +
                                        in-memory dev providers (no vendor)
backend/app/services/social_providers.py server-side id-token verification
                                        (DevHmac + Jwk production seam)
backend/alembic/versions/a41c9f3d5e67_a4_auth_behavior.py
                                        users.password_hash/verified_at,
                                        verification_codes.purpose/attempts
backend/tests/test_auth_a4.py           22 tests — signup/verify/login/session/
                                        password-change behavior
backend/tests/test_auth_otp_a4.py       9 tests — code contract & lifecycle
backend/tests/test_auth_social_a4.py    16 tests — Google/Apple boundary
backend/tests/test_auth_ratelimit_a4.py 10 tests — window math + API 429s
docs/security/authentication.md         security design + rationale (new)
docs/adr/ADR-0006-stdlib-crypto.md      hash everything replayable, stdlib only
docs/adr/ADR-0007-otp-provider-seam.md  OTP delivery behind a provider interface
docs/adr/ADR-0008-social-identity-boundary.md  server-side validation, no linking
docs/engineering/task-a4-report.md      (this report)
```

## Files changed (no new runtime dependencies)

```text
backend/app/api/deps.py            require_context now validates the access
                                   token cryptographically (was A3's 501 stub)
backend/app/api/auth.py            handlers wired to auth_service; new
                                   /verify/resend and /social operations;
                                   409/429 error responses declared
backend/app/schemas/auth.py        additive only: phone identifiers (XOR email),
                                   ResendCodeRequest, SocialLoginRequest,
                                   UserPublic.phone
backend/app/models/user.py         password_hash, verified_at, purpose,
                                   attempts; Identity/Session/VerificationCode
backend/tests/contract_examples.py examples for the two new request schemas
backend/tests/test_openapi_a3.py    CONTRACT_PATHS 25 → 27 paths (31 ops),
                                   PUBLIC_OPERATIONS, 429 declared on auth ops
backend/tests/test_errors_a3.py    auth paths no longer 501; envelope checks
backend/tests/test_domain_a2_part1.py  model fields added in A4
docs/api/auth.md                   rewritten for A4 (phone, resend, social, 429)
docs/api/mobile-contract.md        status note, auth summary, catalog, enums,
                                   checklist updated to 31 operations
docs/api/openapi-notes.md          security/error/501 notes updated for A4
docs/engineering/development.md    migration + auth configuration sections
README.md                          status line + layout (tasks A1–A4)
```

## Contract delivered (each endpoint, as implemented)

| # | Operation | Result |
| - | --------- | ------ |
| 1 | `POST /auth/signup` | 201 `SignupResponse`; code dispatched to email/phone; 409 duplicate; 429 signup cap |
| 2 | `POST /auth/verify` | 200 `SessionResponse`; one-time code consumed, account marked verified; 401 uniformly for wrong/expired/used; 429 on lock/hourly cap |
| 3 | `POST /auth/verify/resend` | 200 `VerificationChallenge`; previous code invalidated; 429 cooldown/hourly; 404 no pending account; 409 already verified |
| 4 | `POST /auth/login` | 200 `SessionResponse`; verified accounts only; 401 uniform for unknown/wrong password; 429 login cap (reset on success) |
| 5 | `POST /auth/social` | 200 `SessionResponse`; server validates id token; 401 invalid; 409 unsafe link; 429 cap |
| 6 | `POST /auth/refresh` | 200 `TokenResponse`; rotation (old token revoked); 401 invalid/expired/replayed |
| 7 | `POST /auth/logout` | 200 `OkResponse`; revokes the session behind the access token; idempotent |
| 8 | `POST /auth/password/change` | 200 `OkResponse`; re-hash + revoke other sessions; 401 wrong current password |

Rules enforced in the service (see `docs/security/authentication.md`): exactly
one identifier per request; emails matched case-insensitively; 6-digit codes
valid 5 minutes, one-time, previous invalidated on resend, 5 attempts then
locked, 60 s resend cooldown; unverified accounts cannot log in; password
hashes and OTP hashes only; sessions rotate on refresh and are revoked by
logout/password change; social identities never auto-link to an existing
password account.

## Security decisions (ADRs added)

- **ADR-0006 — stdlib crypto.** Passwords: `hashlib.scrypt`
  (`N=16384, r=8, p=1`, random 16-byte salt), stored as
  `scrypt$N$r$p$salt$hash`. Codes: HMAC-SHA256 over `target|purpose|code`.
  Refresh tokens: opaque, stored only as SHA-256. Access tokens: stateless
  `user_id.session_id.exp.HMAC-SHA256` — no JWT library, so nothing new to
  install offline and nothing replayable is ever stored in the clear.
- **ADR-0007 — OTP provider seam.** Codes leave the server only through
  `OTPDeliveryProvider.send`; the offline environment ships an in-memory
  provider (so tests/Swagger can read the code), while production implements
  the email/SMS interfaces with the vendor injected by configuration. No vendor
  name appears in business logic.
- **ADR-0008 — social boundary.** The client sends only the provider id token;
  the server verifies signature (dev HMAC / production JWKS), issuer, audience,
  expiry, and subject before believing any claim. A new identity whose verified
  email matches an existing password account is refused with 409 (never
  auto-linked); unverified email claims are dropped rather than trusted.

Anti-enumeration and timing: unknown-identifier logins run a scrypt check
against a fixed dummy hash (`auth_service._dummy_hash`) so the CPU cost matches
a real verification, and the 401 message is identical for unknown identifiers,
wrong passwords, and every code failure.

## Rate limiting

`RateLimiter` is a per-key deque of timestamps (sliding window) with an
injectable clock and a `check/reset/clear` interface — the swap point for a
shared store in a multi-instance deployment. Wired limits: login 10/15 min
(cleared on success), signup 5/h, resend 5/h, verify 20/h, social 10/15 min.
Over the limit raises `429 rate_limited` with a "Try again in N seconds"
message computed from the oldest in-window attempt.

## Data model and migration

Model amendments are additive (`backend/alembic/versions/a41c9f3d5e67_...`):

- `users.password_hash` (String 256, nullable — social-only accounts have none)
  and `users.verified_at` (nullable timestamp);
- `verification_codes.purpose` (default `signup`) and
  `verification_codes.attempts` (default 0), plus the
  `ix_verification_codes_target_purpose` index;
- `sessions.token_hash` (unique) + `revoked_at`, and `identities`
  (unique `provider` + `provider_user_id`) were already in the A2 model and are
  now used.

Migration verified with `alembic current` → `a41c9f3d5e67 (head)`; the
downgrade drops every added column and the index.

## Tests added — 57 new, suite now 218 green

| File | Tests | Coverage |
| ---- | ----- | -------- |
| `test_auth_a4.py` | 22 | signup 201 + pending state; duplicate email 409; phone signup; email case-insensitivity; password stored as scrypt and never plaintext; verify consumes the code and starts a session; verify with wrong/expired code → 401; login unknown vs wrong-password parity; login unverified → 401; refresh rotation + old-token replay → 401; logout revokes (refresh then fails) and is idempotent; expired refresh rejected; password change requires the current password, re-hashes, and revokes other sessions while keeping the caller's; unauthenticated boundary (no/forged/expired token → 401) |
| `test_auth_otp_a4.py` | 9 | settings contract (6 digits / 300 s / 5 attempts / 60 s); code is 6 digits and hashed at rest; correct code verifies; wrong code 401 then lock → 429 after 5 attempts; expired code 401 and single-use (reuse → 401); resend invalidates the previous code; resend inside the cooldown → 429 |
| `test_auth_social_a4.py` | 16 | Google/Apple create verified accounts (no password) + identity row; repeat sign-in returns the same user (no duplicates); bad signature / expired / wrong audience / wrong issuer / malformed / missing subject → 401; unknown provider → 422; verified email matching a password account → 409 with no identity attached; unverified email claim is dropped; social throttling → 429; provider unit behavior of the validation boundary |
| `test_auth_ratelimit_a4.py` | 10 | window allows up to the limit then blocks; window slides; retry-after countdown; per-key isolation + reset; login lockout → 429 (correct password also refused); successful login resets the window; limits are per-identifier; signup cap; verify hourly cap; resend hourly cap |

Amended contract tests keep A3 honest: `test_openapi_a3.py` now asserts 27
paths / 31 operations, the new public operations, no `501` on `/auth`, and that
every credential/code operation declares `429`; `contract_examples.py` gained
`ResendCodeRequest`/`SocialLoginRequest` examples validated key-set-strict.

## Problems and fixes

1. **Editor size limits.** Several source files exceed the ~6000-character
   single-edit budget; a large create failed partway and left a partial file
   (rebuilt in chunks afterwards). Fix: all new files were written in small
   appended chunks and then verified by reading them back plus running the
   suite — never trust an unverified write. This is why every file in this
   report was re-read/validated after writing.
2. **`cryptography`/JWT unavailable offline.** No RS256 verification, no JWT
   library. Fix: stdlib scrypt/HMAC design (ADR-0006) with documented
   production seams (`JwkSocialProvider`) rather than dropping the features.
3. **Ruff after wiring.** `ruff check app tests` reported 3× `UP012`
   (needless `encode("utf-8")`), `I001` import order in `auth_service.py`, and
   three `E501` long lines in `api/auth.py` / `auth_service.py`. Fix:
   `ruff check --fix`, plus manual wrapping of the descriptions and hoisting
   the duplicate-identity message into a variable.
4. **Unused local in a new test** (`F841` in `test_auth_a4.py` when the helper's
   return value was dropped) and a meaningless assertion in
   `test_auth_otp_a4.py`. Fix: call the helper without binding, and assert the
   code is absent from the *response* instead.
5. **`-q` twice hides the pytest summary.** `addopts` already sets `-q`, so
   adding another produced `-qq` and no "218 passed" line, which looked like an
   empty run. Fix: run `pytest tests` without an extra `-q` when the summary is
   needed.
6. **Signup-cap test off-by-one.** The first version expected `429` on the 5th
   signup, but a limit of 5 allows five attempts — the block lands on the 6th.
   Fixed by looping the full budget before asserting the block.
7. **Format check was mis-verified.** `ruff format --check app tests` run with
   stderr redirected printed nothing, which was read as "clean"; capturing the
   exit code revealed 11 files (`api/auth.py`, `core/config.py`,
   `models/user.py`, `services/*.py`, and the four new test files) that would be
   reformatted. Fix: `ruff format app tests` (11 reformatted, 52 unchanged),
   then re-ran `ruff check`, `ruff format --check` (63 already formatted) and
   the suite. Lesson: always check `$LASTEXITCODE`, never an empty-looking
   output.

## Remaining warnings / follow-ups

- **`secret_key` default is dev-only.** It signs access tokens and OTP hashes;
  production must set `SECRET_KEY` (documented in
  `docs/security/authentication.md` §7) — a leaked/rotated value invalidates
  all tokens and pending codes.
- **Rate limiter is in-process.** Single-instance only; a shared store must be
  swapped in behind `RateLimiter` for multi-instance deployments.
- **OTP backend is `memory`.** Production must implement the email/SMS
  provider or nobody can complete signup.
- **Social verification is HMAC in dev.** Real Google/Apple tokens are RS256
  and need JWKS verification (`JwkSocialProvider`) — requires the
  `cryptography` package, unavailable here.
- **Profile and the non-auth domains still return `501`** (unchanged from A3);
  `/auth` now returns real behavior for every documented case.
- **No email-change, account-deletion, or MFA flows yet** — later tasks; each
  must re-verify and revoke sessions when it lands.
- **No `Retry-After` header.** `429` bodies carry the wait time in the message;
  adding the header is a safe additive follow-up.

## Success-condition checklist

1. Signup with email **and** phone, duplicates → `409`, case-insensitive
   emails — done (`auth_service.signup`, tests in `test_auth_a4.py`).
2. Email/phone OTP: 6 digits, hashed at rest, 5-minute TTL, one-time, previous
   code invalidated on resend, 5-attempt lock, 60 s cooldown, resend hourly cap
   — done (`test_auth_otp_a4.py`, `test_auth_ratelimit_a4.py`).
3. Password login for verified accounts only; uniform `401` for unknown vs
   wrong password with equal timing — done.
4. Sessions and refresh: rotation on use, replay rejected, expiry enforced,
   logout revokes, password change revokes other sessions — done.
5. Google/Apple social login validated **server-side** (signature, issuer,
   audience, expiry, subject) with no unsafe auto-linking — done
   (`test_auth_social_a4.py`).
6. Rate limiting on login/signup/resend/verify/social with `429 rate_limited`
   — done (window unit tests + API 429s).
7. No frozen A3 shape changed; new shapes additive only; OpenAPI still
   complete (`/docs`, 27 paths / 31 operations) — done
   (`test_openapi_a3.py`, `test_contracts_a3.py`).
8. Automated API tests for every rule above — done (57 new tests; suite 218
   green).
9. Docs updated: `docs/api/auth.md`, `docs/api/mobile-contract.md`,
   `docs/api/openapi-notes.md`, new `docs/security/authentication.md`, three
   new ADRs — done.
10. `pytest` + `ruff check app tests` + `ruff format --check app tests` green —
    done (218 passed in 5.90 s; All checks passed!; 63 files already formatted).