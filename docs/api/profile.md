# Profile API — `/api/v1/profile` (Task A5)

Contract reference for the Android/iOS apps. Overview and error handling:
`docs/api/mobile-contract.md`. Schemas: `backend/app/schemas/profile.py`.
Behavior: `backend/app/services/profile_service.py`.

**Status:** implemented in Task A5 on top of the frozen A3 shapes — the shapes
are unchanged except additive fields (`name`, `age`, `gender`, `height`,
`height_unit`, `weight`, `weight_unit`); `PUT /profile` was added as a
same-semantics alias of `PATCH`.

Profile data (name, age, gender, height, weight, locale, timezone) lives in
`user_profiles` and is fully separate from authentication credentials
(`users.password_hash`, codes, tokens — owned by the auth domain). It carries
no medical interpretation: the API only refuses values no human body can have.

## Identity

Requires `Authorization: Bearer <access_token>` on every call. Identity comes
only from the token (ADR-0002) — the update body never carries `user_id`
(sending it is `422`). Responses expose the server-assigned `user_id` for
reference; clients must ignore it for authorization. A well-signed token for a
deleted account answers `401 unauthorized`.

## Endpoints

### GET `/api/v1/profile` — 200

Returns the authenticated user's account plus profile fields — never anyone
else's.

The profile row is **provisioned empty on first read** (all profile fields
`null`, `created_at`/`updated_at` set), so a fresh account immediately has a
profile to edit.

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

- `name` is the profile-facing name; `display_name` is its frozen A3 alias —
  both always carry the same value (stored once in `users.display_name`,
  ADR-0009). A name chosen at signup appears here immediately.
- `email`/`phone` identify the account; they are read-only here.

Errors: `401` (missing/invalid token).

### PATCH `/api/v1/profile` — 200, and PUT `/api/v1/profile` — 200

Both verbs share **identical partial-update semantics**: only the fields
present in the body change, an explicit `null` clears a field, and at least
one field is required (otherwise `422`). The client may send one field or the
whole profile on either verb.

Request (`ProfileUpdate`) — send only what changes:

```json
{"age": 34, "weight": 62.5, "weight_unit": "kg"}
```

```json
{"name": "Sara", "gender": "female", "height": 168.0, "height_unit": "cm"}
```

Field rules:

- `name` (1–120 chars, blank rejected, surrounding whitespace trimmed).
  `display_name` is accepted as a synonym; sending both with different values
  is `422` (they are the same field — send one).
- `age`: integer, 0–130 (completed years).
- `gender`: `female`, `male`, `other`, or `prefer_not_to_say`.
- `height` + `height_unit` and `weight` + `weight_unit` **always travel
  together**: sending a value without its unit, a unit without its value, or
  `{"height": null}` without `{"height_unit": null}` is `422`. A unit-only
  edit is refused on purpose — it would silently reinterpret the stored value
  (150 "cm" must never become 150 "in").
- Accepted units: height `cm` / `m` / `in`; weight `kg` / `lb`.
- Ranges reject only the physically impossible (per unit): height 30–300 cm,
  0.3–3.0 m, 12–120 in; weight 1–500 kg, 2–1100 lb. A realistic-but-unusual
  value (e.g. 45 kg at age 110) passes — interpretation belongs to analytics,
  AI context, and reports, not this endpoint.
- `locale`: BCP-47 tag, max 16 (e.g. `fa-IR`). `timezone`: IANA name, max 64
  (e.g. `Asia/Tehran`).

Response 200: the updated `ProfileRead`.

Errors: `401` (missing/invalid token); `422` (empty body, a `user_id` in the
body, conflicting `name`/`display_name`, unit incoherence, or an impossible
value).

## Auditability and persistence

- `created_at` is set once when the row is provisioned and never changes;
  `updated_at` advances on every update.
- Updates are plain persisted rows: they survive logout/login and are visible
  to every new session immediately.

## For analytics / AI / reports consumers

Measurements are stored as value+unit pairs. Convert with the helpers in
`backend/app/services/profile_service.py` instead of re-implementing unit
maths:

```python
from app.services.profile_service import canonical_measurements

canonical_measurements(profile_row)  # {"height_cm": ..., "weight_kg": ...}
```

Conversions: `cm × 1`, `m × 100`, `in × 2.54` → cm; `kg × 1`,
`lb × 0.45359237` → kg (rounded to 4 decimals; `None` when unset).

## Security rules

- The body never carries identity; targeting another user structurally
  fails — there is no parameter to tamper with (ADR-0002).
- The response never contains credentials: no password, hash, code, or token
  fields exist on this contract (asserted by tests on all three verbs).
