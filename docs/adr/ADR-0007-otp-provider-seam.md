# ADR-0007: OTP Delivery Behind a Provider Interface (No Hard-Coded Vendor)

Status: Accepted — 2026-10-03 (Task A4)

## Context

Signup and password recovery need to deliver a 6-digit code to an email
address or phone number. The temptation is to call one vendor SDK
(Twilio/SES/Firebase) directly from the signup service. That hard-codes a
vendor into business logic, makes local development impossible without
credentials, and — worse — invites tests and puzzles where the code is logged
or returned in the API response just to make development convenient.

## Decision

1. One interface, `OTPDeliveryProvider` (`send(target, code)`), is the **only**
   way a code leaves the server (`app/services/otp_providers.py`).
2. Development ships `InMemoryOTPProvider`, which captures sends so tests and
   the Swagger UI can read the code back. Selection is by configuration
   (`otp_delivery_backend`, default `memory`) — no vendor name appears in any
   service or schema.
3. Production deployments implement `EmailOTPProvider` / `SMSOTPProvider`
   (or point the same interface at their vendor) and register it at the
   selection seam; issuer/vendor details come from configuration, never from
   literals in code.
4. The code is **never** returned in an API response and never logged, in any
   environment; the only leak in dev is the in-memory capture buffer, which is
   cleared per test.

## Consequences

- The auth service contains no vendor SDK, so swapping providers is a
  configuration change plus one class.
- Tests exercise the real dispatch path (the same `send` call production uses)
  while remaining fully offline and deterministic.
- Cost: a development deployment can capture codes in process memory, so the
  `memory` backend must never be selected in production — called out as a
  warning in `docs/security/authentication.md` §7.