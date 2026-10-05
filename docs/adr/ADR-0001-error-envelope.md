# ADR-0001: One API Error Envelope with Request IDs

Status: Accepted — 2026-10-03 (Task A3)

## Context

Android and iOS need a single, predictable way to parse failures. FastAPI's
defaults return three different shapes (`{"detail": ...}` for HTTP errors,
`{"detail": [...]}` for validation, plain text for Starlette 404/405), and
support needs correlation between a user-reported failure and server logs.

## Decision

Every failing `/api/v1` response uses exactly one envelope:

```json
{"error": {"code": "...", "message": "...", "request_id": "...", "details": [...]}}
```

- `code`: machine-readable, lowercase snake_case, from a fixed set of 9
  (`validation_error`, `unauthorized`, `forbidden`, `not_found`,
  `method_not_allowed`, `conflict`, `rate_limited`, `internal_error`,
  `not_implemented`) — defined as a `Literal` in `app/core/errors.py`.
- `message`: human-readable English, safe to log and display.
- `request_id`: mirrors the `X-Request-ID` response header.
- `details`: field-level problems, only on `validation_error`.

Implementation: `ApiException` + `register_exception_handlers()` override
`ApiException`, `RequestValidationError`, `HTTPException`, and the generic
`Exception`; `RequestIdMiddleware` accepts or generates the id (max 128 chars,
UUID hex when absent) and stamps it on every response header.

## Consequences

- Apps write exactly one error parser; QA can quote `request_id` in bugs.
- FastAPI's stock `{"detail": ...}` never reaches clients — tests in
  `tests/test_errors_a3.py` lock this.
- Unhandled 500s log the id via `logger.exception`; the body carries it even
  when the header could not be attached.
- Adding a new code means updating the `Literal`, docs, and the test that
  asserts the 9-code set — an explicit, reviewed change.
