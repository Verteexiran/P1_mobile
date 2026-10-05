# Task A5 Report — User Profile System

Date: 2026-10-03. Environment: Windows 11, VS Code terminal (PowerShell),
Python 3.13, offline wheel environment. Read first:
`docs/engineering/task-a4-report.md`, `docs/api/profile.md`,
`docs/adr/ADR-0009-profile-name-and-separation.md`.

Goal: implement the user profile system (name, age, gender, height, weight)
behind the contracts frozen in Task A3 — on top of the Task A4 auth behavior —
keeping profile data separate from credentials, with full validation,
auditability, tests, and docs.

## Files created

```text
backend/app/services/profile_service.py   read/update logic + canonical
                                            metric helpers (cm/kg)
backend/alembic/versions/b52d0e4f6a78_a5_profile_data.py
                                            age, gender, height_value/unit,
                                            weight_value/unit on user_profiles
backend/tests/test_profile_a5.py          39 tests (see below)
docs/api/profile.md                       profile contract reference (new)
docs/adr/ADR-0009-profile-name-and-separation.md
                                            name/display_name alias + separation
docs/engineering/task-a5-report.md        (this report)
```

## Files changed (no new runtime dependencies)

```text
backend/app/models/user.py           UserProfile gains the six A5 columns
backend/app/schemas/profile.py       ProfileRead/ProfileUpdate extended
                                       additively (demographics + units)
backend/app/api/profile.py           GET + PATCH + PUT implemented (thin
                                       handlers; PUT is a same-semantics alias)
backend/app/api/v1.py                profile router declares PROFILE_RESPONSES
                                       (401/422, no 501)
backend/tests/contract_examples.py   ProfileRead/ProfileUpdate examples now
                                       carry the new demographics
backend/tests/test_openapi_a3.py     /profile gains "put"; profile ops leave
                                       the 501 set and assert 401; rate-limit
                                       set narrowed to the A4 limiter
backend/tests/test_auth_a4.py        boundary test: valid token → 200 profile
backend/tests/test_domain_a2_part1.py  head revision now b52d0e4f6a78
docs/api/auth.md                     profile section rewritten (implemented)
docs/api/mobile-contract.md          status, endpoints, catalog, checklist
docs/api/openapi-notes.md            32 operations; profile 401/422 only
docs/domain/overview.md              user_profiles columns updated
docs/engineering/development.md      third migration revision documented
README.md                            tasks A1–A5
```

## Behavior delivered

- **Create:** first `GET` provisions an empty profile row (all fields null,
  timestamps set); `PUT` with a full payload creates/updates in one call.
- **Read:** `GET /profile` returns the account (`user_id`, `email`, `phone`)
  plus every profile field (`name`/`display_name`, `age`, `gender`,
  `height`/`height_unit`, `weight`/`weight_unit`, `locale`, `timezone`,
  `created_at`, `updated_at`) — the caller's only.
- **Update:** `PATCH` and `PUT` share identical partial semantics — only
  present fields change, explicit `null` clears, at least one field required.
  `name` writes through to `users.display_name` (ADR-0009).
- **Auth boundary:** every verb needs the token; forged tokens and tokens for
  deleted accounts are `401`. No `user_id` exists in the update schema —
  sending one is `422` (ADR-0002).
- **Validation:** age 0–130 integer; gender from the four categories; height
  30–300 cm / 0.3–3.0 m / 12–120 in; weight 1–500 kg / 2–1100 lb; value and
  unit must travel together (unit-only edits refused so 150 "cm" can never
  become 150 "in"; clearing takes both halves). Only physically-impossible
  values are refused — no clinical judgement.
- **Audit/persistence:** `created_at` stable, `updated_at` advances, rows
  survive logout/login and are visible to new sessions; responses never
  contain credentials.
- **Downstream:** `canonical_height_cm` / `canonical_weight_kg` /
  `canonical_measurements` convert stored pairs to cm/kg for analytics, AI
  context, and reports.

## Tests (39 in `test_profile_a5.py` + updated contract tests)

| Area | Tests |
| ---- | ----- |
| Auth boundary | read/write require token, forged token, deleted-account token |
| Create/read | first read provisions + persists, account display name, PUT full payload, frozen shape, values in DB |
| Partial update | PATCH touches only sent fields, others preserved, explicit null clears, measurement clear, PUT≡PATCH, name alias, name conflict 422 |
| Cross-user | no identity field, body `user_id` rejected + victim untouched, read/write isolation |
| Validation | empty body, age range/type + boundaries, gender, unit coherence both ways, impossible heights/weights, imperial accepted, no clinical judgement, rejected update leaves row unchanged |
| Audit/persist | timestamps, no credentials on any verb, survives logout+login, visible to new session, schema columns, canonical helpers |

Quality gate: `pytest` (full suite green), `ruff check app tests` clean,
`ruff format --check app tests` clean, `alembic current` → `b52d0e4f6a78`
(after `upgrade head`).

## What is intentionally not in Task A5

- No email/phone change, account deletion, or avatar upload — same v1
  additive-only rule applies when they land.
- No clinical validation or derived metrics (BMI etc.) — analytics/AI/report
  tasks consume the canonical helpers.
- Profile is not rate limited (unlike the `/auth` credential/code surface).
