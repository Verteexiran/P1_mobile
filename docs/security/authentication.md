# Authentication Security — Design and Rationale (Task A4)

How credentials, codes, tokens, and social identities are protected in this
backend, and why each rule exists. Companion documents:
`docs/api/auth.md` (contract), `docs/adr/ADR-0002-auth-context.md` (identity
source), `docs/api/mobile-contract.md` (client rules).

## 1. What is stored, what is never stored

| Secret                | Stored as                                              | Never stored            |
| --------------------- | ------------------------------------------------------ | ----------------------- |
| User password         | `scrypt$N$r$p$salt$hash` (per-user random 16-byte salt) | plaintext, reversible   |
| Verification code     | `HMAC-SHA256(secret, target\|purpose\|code)` hex        | the 6 digits themselves |
| Refresh token         | `SHA-256(token)` hex in `sessions.token_hash`           | the token itself        |
| Access token          | nothing (stateless, validated by signature)             | —                       |
| Social id token       | nothing (validated per request)                         | —                       |

No code, password, or token is ever written to logs, returned in a response
body, or placed in a URL query string (`auth.md` §Security rules). Sole
exception: development only (`APP_ENV=development`) prints the signup code
to the backend console so testers can complete signup (§3); any other
environment logs nothing.

Implementation: `backend/app/core/security.py`.

## 2. Password hashing

- **Algorithm:** `hashlib.scrypt` from the standard library —
  `N=16384, r=8, p=1, dklen=32`, random 16-byte salt per password. scrypt is
  memory-hard, so GPU/ASIC guessing is expensive.
- **Verification** recomputes the derivation with the stored parameters and
  compares with `hmac.compare_digest` (constant time).
- **Why not bcrypt/argon2:** this environment installs wheels offline and
  cannot add native dependencies. scrypt is in the stdlib, needs no
  compilation, and is an acceptable memory-hard KDF. The stored format carries
  its parameters, so a future migration to argon2id can re-hash on next login
  without breaking existing rows.
- **Login timing:** for an unknown identifier the service still runs one
  verification against a fixed dummy hash, so "no such user" and "wrong
  password" take the same time and return the same `401` message
  (`auth_service._dummy_hash`).
- **Social-only accounts** have `password_hash = NULL`; password login for them
  fails with the same generic `401`, and there is no password to steal.

## 3. Verification codes (OTP)

| Rule                  | Value                            |
| --------------------- | -------------------------------- |
| Length / alphabet     | 6 digits (`secrets.randbelow`)   |
| Lifetime              | 300 s (5 min)                    |
| Uses per code         | 1 (consumed on success)          |
| Wrong attempts        | 5, then the code locks (`429`)   |
| Resend cooldown       | 60 s per target                  |
| Prior code on resend  | immediately invalidated          |
| Delivery              | `OTPDeliveryProvider.send` only  |

- The code is generated with `secrets` (CSPRNG) and stored only as an HMAC
  hash, so a database leak does not reveal live codes.
- Only **one active code per (target, purpose)**; issuing a new one stamps
  `consumed_at` on all outstanding rows, so an old code can never be replayed.
- The expired-code path also consumes the row: expiry and reuse are
  indistinguishable to the client (`401`, one message).
- Wrong guesses increment `VerificationCode.attempts`; at the cap every further
  attempt — including the correct code — answers `429` until a fresh code is
  requested.
- The code never appears in an API response; in this offline environment the
  development provider keeps it in memory for tests and Swagger UI. Production
  deployments register a real email/SMS provider behind the same interface.
- **Development console logging (hotfix).** When `APP_ENV=development`
  (the default), `auth_service.issue_otp` additionally logs
  `OTP for <target>: <code> (expires in N minutes)` at INFO level to the
  backend terminal, so testers can read the code straight from the console.
  The gate is an exact string comparison against `development`; production
  deployments (any other `APP_ENV`) log nothing, and the stored row remains
  an HMAC hash in every environment.

Implementation: `auth_service.issue_otp` / `verify_code` /
`resend_code`; `services/otp_providers.py`.

## 4. Sessions and tokens

**Access token (stateless).** `<user_id>.<session_id>.<exp_unix>.<sig>` where
`sig = HMAC-SHA256(secret_key, "user_id.session_id.exp")` in url-safe base64.
Protected requests verify signature + expiry and then load the session row to
confirm it is not revoked; no server-side token store is needed, which keeps
verification O(1) and makes the format trivially portable.

**Refresh token (opaque, stateful).** `secrets.token_urlsafe(48)` (384 bits).
Only `SHA-256(token)` is stored (`sessions.token_hash`), so a database dump
does not yield usable tokens.

| Property           | Access token            | Refresh token         |
| ------------------ | ----------------------- | --------------------- |
| Lifetime           | 900 s (15 min)          | 2592000 s (30 days)   |
| Transport          | `Authorization: Bearer` | request body only     |
| Stored server-side | no (signature checked)  | SHA-256 digest        |
| Revocable          | via session row         | yes (`revoked_at`)    |

**Rotation and replay.** Every refresh revokes the presented row and issues a
new one. Replaying the old token finds `revoked_at` set → `401`. A stolen
refresh token therefore stops working as soon as the legitimate client
refreshes. Logout revokes the current session; password change revokes every
other session of the user.

**Expiry handling.** `expires_at` is compared in UTC; SQLite may return naive
datetimes, so values are normalized (`auth_service._aware`) rather than
trusted as-is.

## 5. Rate limiting

`RateLimiter` (`backend/app/core/rate_limit.py`) is a per-key deque of attempt
timestamps — a sliding window. Over the limit it raises
`429 rate_limited` with a message that includes the exact seconds until the
oldest attempt leaves the window.

| Key                       | Limit | Window                     |
| ------------------------- | ----- | -------------------------- |
| `login:<identifier>`      | 10    | 15 min (cleared on success)|
| `signup:<identifier>`     | 5     | 1 h                        |
| `resend:<identifier>`     | 5     | 1 h                        |
| `verify:<identifier>`     | 20    | 1 h                        |
| `login:social:<provider>` | 10    | 15 min                     |

Purpose: slow credential stuffing and SMS/email pumping (the OTP caps are what
stop an attacker from turning the service into a free SMS gateway). Limits are
keyed by identifier, so one abusive target cannot lock out everybody else.

**Production seam:** the class is in-process only (single instance). The
`check/reset/clear` interface is the swap point for a shared store (e.g.
Redis) in a multi-instance deployment; the API behavior (`429` +
`rate_limited`) stays identical. `clock` is injectable, which is how the tests
exercise window arithmetic deterministically.

## 6. Social sign-in — the validation boundary

The mobile client sends only an `id_token`; **nothing in it is trusted** until
the server verifies it:

1. **signature** — the token must be signed by the provider (dev: HMAC with a
   configured secret; production: RS256 against the provider JWKS);
2. **issuer** — must equal the configured issuer (`accounts.google.com` /
   `appleid.apple.com`);
3. **audience** — must equal our configured client id (a token minted for
   another app is rejected);
4. **expiry** — `exp` must be in the future;
5. **subject** — `sub` must be a non-empty string; it is the only thing used
   as the provider identity key.

Decision table after verification:

| Situation                                            | Result |
| ---------------------------------------------------- | ------ |
| Identity already linked                              | login to that same user (200) |
| New identity, no matching account                    | verified account created, identity linked (200) |
| New identity, **verified** email matches an existing password account | `409 conflict` — never auto-link |
| Email claim present but **not** verified             | claim dropped (`email = NULL`); no linking |
| Token fails any check above                          | `401 unauthorized` |

Why refuse the auto-link: an attacker who controls a provider account with a
victim's email address (or a provider that returns unverified addresses) could
otherwise inherit the victim's existing account. Requiring the password login
keeps the account's original owner in control.

Social-only accounts get `password_hash = NULL` and `verified_at = now()` (the
provider vouched for the identity), so they can use social sign-in but not
password login.

Implementation: `services/social_providers.py` (`DevHmacSocialProvider`, plus
the `JwkSocialProvider` production seam), `auth_service.social_login`.

## 7. Configuration

| Setting                        | Default (dev)                              | Notes |
| ------------------------------ | ------------------------------------------ | ----- |
| `secret_key`                   | `dev-only-secret-key-change-in-production` | **MUST** be set via env `SECRET_KEY` in production — it signs access tokens and OTP hashes |
| `access_token_ttl`             | 900                                        | seconds |
| `refresh_token_ttl`            | 2592000                                    | seconds |
| `otp_ttl_seconds`              | 300                                        | code lifetime |
| `otp_max_attempts`             | 5                                          | per code |
| `otp_resend_cooldown_seconds`  | 60                                         | between sends |
| `otp_resend_max_per_hour`      | 5                                          | per target |
| `otp_verify_max_per_hour`      | 20                                         | per target |
| `login_max_attempts` / `login_window_seconds` | 10 / 900                    | per identifier |
| `signup_max_per_hour`          | 5                                          | per identifier |
| `otp_delivery_backend`         | `memory`                                   | production deployments register a real provider |
| `google_client_id` / `google_issuer` / `google_dev_token_secret` | dev values | issuer + audience come from config, never code literals |
| `apple_client_id` / `apple_issuer` / `apple_dev_token_secret`    | dev values | same |

**Warnings.** (1) The default `secret_key` is development-only: rotating it
invalidates every access token and pending OTP, and a leaked value lets anyone
mint access tokens — always override it. (2) `otp_delivery_backend = memory`
captures codes in process memory only; a real deployment must implement an
email/SMS provider before going live, otherwise nobody can complete signup.

## 8. Known limitations / production seams

- **In-process rate limiter** — not shared across instances (see §5).
- **In-process OTP capture** — development provider only (see §7); the
  `EmailOTPProvider`/`SMSOTPProvider` interfaces are the seam.
- **HMAC social tokens in dev** — real Google/Apple tokens are RS256 and must
  be verified against the provider JWKS; `JwkSocialProvider` is the documented
  interface (RS256 needs the `cryptography` package, unavailable offline).
- **No email-change or account-deletion flow yet** — later tasks; both must
  re-verify and revoke sessions when they land.
- **No MFA/step-up** — a password change revokes other sessions but does not
  require a fresh code; revisit if the threat model demands it.

## 9. Test coverage map

| Rule under test | Test file |
| --------------- | --------- |
| Password hashing/no plaintext, duplicate → 409, unverified → 401, login, session revocation, password change | `backend/tests/test_auth_a4.py` |
| Code length/hash/TTL/reuse/lock/cooldown/prior-code invalidation | `backend/tests/test_auth_otp_a4.py` |
| Social validation failures, safe linking, provider unit behavior | `backend/tests/test_auth_social_a4.py` |
| Sliding-window arithmetic + API `429`s (login/signup/verify/resend) | `backend/tests/test_auth_ratelimit_a4.py` |