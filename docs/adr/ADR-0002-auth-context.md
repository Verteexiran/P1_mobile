# ADR-0002: Identity Comes Only from the Authentication Context

Status: Accepted — 2026-10-03 (Task A3)

## Context

Every user-scoped endpoint must know *which* user is calling. The tempting
shortcut — accepting `user_id` in the request body or query string — lets a
client read or mutate another user's data if authorization is ever skipped,
and it pollutes every schema with a field the client must never trust.

## Decision

1. A single dependency, `require_user` in `app/api/deps.py`, is the **only**
   way an endpoint learns the caller. It reads `Authorization: Bearer ...`
   via `HTTPBearer(auto_error=False)` and resolves to the user id.
2. No API request schema contains `user_id`. The A2 service-level schema
   `HealthRecordCreate` keeps `user_id` for internal layer use; the API
   schema `HealthRecordCreateRequest` does not — asserted by
   `test_api_create_body_never_carries_user_identity`.
3. Missing header → final-contract `401 unauthorized`. Header present →
   `501 not_implemented` until a later task replaces the dependency body with
   real token validation (the signature and call sites never change).
4. Responses expose `user_id` (e.g. `ProfileRead`) because the server — not
   the client — assigns it; clients must ignore it for authorization.

## Consequences

- Swapping in real auth is a one-function change; 20+ endpoints and their
  OpenAPI security declarations are already wired.
- End-to-end "access someone else's record" bugs become structurally
  impossible through request parameters.
- Integration tests can authenticate by mocking `require_user` (dependency
  override) without touching request shapes.
- Any future endpoint that tries to accept identity in its body fails the
  contract tests by design.
