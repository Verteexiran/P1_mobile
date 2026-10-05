# ADR-0004: Freeze Contracts First, Implement Later (501 Stubs)

Status: Accepted — 2026-10-03 (Task A3)

## Context

Android and iOS development starts before backend business logic exists.
Without a frozen contract the apps would invent shapes, then churn when the
server lands. The task explicitly forbids implementing every endpoint's
logic — the goal is to freeze contracts and boundaries.

## Decision

1. Every endpoint exists as a real FastAPI route with final Pydantic request
   and response schemas, status codes, summaries, tags, security, and shared
   error responses — so `GET /openapi.json` and `/docs` are complete.
2. Handler bodies raise `ApiException(501, "not_implemented", ...)`; the
   `require_user` dependency returns `401` without a token and `501` with one.
   No database or service logic runs in any new endpoint.
3. **Strict example tests** (`tests/contract_examples.py` +
   `tests/test_contracts_a3.py`): every schema (56) must have a canonical
   example with *exactly* its fields; validation is key-set-strict. Adding a
   schema field without updating the example and docs fails CI.
4. The frozen path/method inventory is asserted
   (`tests/test_openapi_a3.py::CONTRACT_PATHS`, 25 paths); an undocumented
   new path fails the suite.
5. `501` responses are part of the temporary contract and documented as such;
   they vanish endpoint-by-endpoint as implementation tasks land.

## Consequences

- Mobile teams can start today against `docs/api/mobile-contract.md` and the
  live Swagger UI with zero backend logic merged.
- Contract drift (renamed field, dropped endpoint, changed status code)
  breaks tests instead of shipping silently.
- Later tasks implement handlers without touching schemas — if they must
  change a shape, that is a reviewed contract change, not a refactor.
- Cost: stubs must be kept honest (no schema may exist only on paper);
  the example tests pay for that.
