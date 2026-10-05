# ADR-0008: Social Sign-In Is Verified Server-Side and Never Auto-Links

Status: Accepted — 2026-10-03 (Task A4)

## Context

Google/Apple sign-in gives the app an `id_token` that contains claims (issuer,
audience, subject, email, `email_verified`, name). The client could send just
the claims, or the server could trust the token without verifying it — both
are the classic account-takeover path: an attacker submits claims naming a
victim's email and inherits the account. Auto-linking a provider identity to an
existing password account by email alone has the same failure mode, because
email ownership at one provider is not proof of account ownership here.

## Decision

1. The mobile client sends only the **raw `id_token`** (`POST /auth/social`);
   no claim from the client is used for authorization.
2. The server verifies, in order: **signature** (dev: HMAC via
   `DevHmacSocialProvider`; production: RS256 against the provider JWKS behind
   the `JwkSocialProvider` interface), **issuer**, **audience**, **expiry**,
   and a non-empty **subject**. Any failure → `401 unauthorized`.
3. The verified `sub` is the identity key. An already-linked identity logs into
   that same user every time (no duplicate accounts).
4. A **new** identity whose *verified* email matches an existing password
   account is **refused** with `409 conflict` — the user must sign in with the
   password. Provider identities are never auto-linked to existing accounts.
5. An email claim that is present but **not** verified is dropped
   (`email = NULL`); it is never used for linking or lookup.
6. Social-only accounts are created with `password_hash = NULL` and
   `verified_at = now()`.

## Consequences

- Compromising (or forging) client claims cannot reach any existing account;
  the account-takeover-by-email path is closed structurally.
- Issuer, audience, and JWKS URI are configuration, so the same code serves
  Google and Apple (and any future provider) without literals in logic.
- Cost: users who signed up with a password and later try social sign-in with
  the same email get a `409` and must use their password — a deliberate
  friction/no-takeover trade-off, documented in `docs/api/auth.md`.
- Cost: RS256 verification is a documented TODO for production because the
  `cryptography` package cannot be installed in this offline environment; the
  development verifier exercises real HMAC verification in the meantime.