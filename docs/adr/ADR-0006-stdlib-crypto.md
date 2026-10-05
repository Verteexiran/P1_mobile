# ADR-0006: Hash Everything Replayable with Stdlib Crypto

Status: Accepted — 2026-10-03 (Task A4)

## Context

The A4 task asks for password hashing, one-time verification codes, and
session tokens — all of which must survive a database leak. The obvious
choices (`passlib`/bcrypt/argon2, PyJWT, `python-jose`) pull native wheels or
extra runtime dependencies, and this project's environment installs wheels
**offline**: `pip install` cannot reach an index, and `cryptography` is not
available, so anything requiring it cannot be imported at all.

## Decision

1. **Passwords** — `hashlib.scrypt` (stdlib), `N=16384, r=8, p=1, dklen=32`,
   random 16-byte salt per user. Stored as
   `scrypt$N$r$p$salt_b64$hash_b64` so parameters travel with the hash.
2. **Verification codes** — stored only as
   `HMAC-SHA256(secret_key, "target|purpose|code")`, never plaintext; the code
   itself is generated with `secrets`.
3. **Refresh tokens** — opaque `secrets.token_urlsafe(48)`; only
   `SHA-256(token)` is stored.
4. **Access tokens** — stateless `user_id.session_id.exp.HMAC-SHA256(sig)`
   instead of a signed JWT; verification is signature + expiry + session-row
   revocation check.
5. **No new dependencies** — `backend/app/core/security.py` is stdlib only.

## Consequences

- Nothing replayable is ever stored in a recoverable form; a database dump
  yields no passwords, codes, or usable refresh tokens.
- The stored hash format is self-describing, so migrating to argon2id later
  re-hashes on next successful login without breaking existing rows.
- Trade-off: our access tokens are bespoke rather than JWT-standard, so
  third-party services cannot introspect them — acceptable because nothing
  outside this backend consumes them, and the format is documented in
  `docs/security/authentication.md` §4.
- Trade-off: scrypt in pure Python stdlib is fast enough at this cost factor
  for the expected load; revisit if throughput demands a native KDF.