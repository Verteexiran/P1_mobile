# ADR-0009: Profile Name Lives in `users.display_name`; Profile Data Stays Out of Credentials

Status: Accepted — 2026-10-03 (Task A5)

## Context

Task A3 froze `ProfileRead.display_name` (sourced from `users.display_name`).
Task A5 adds a profile-facing `name` plus demographics (`age`, `gender`,
`height`, `weight`) on top of that frozen contract while keeping profile data
separate from authentication credentials (Task A4 owns `users.password_hash`,
codes, tokens, sessions). Two designs were possible: store the name twice
(`users.display_name` + a `user_profiles.name` column that must be kept in
sync), or treat them as one field.

## Decision

1. `name` and `display_name` are the **same field**. A single column —
   `users.display_name`, the frozen A3 field — is the source of truth.
   `ProfileRead` returns it under both keys; `ProfileUpdate` accepts either
   key; sending both with different values is `422`. No new column exists.
2. Demographics (`age`, `gender`, `height_value`/`height_unit`,
   `weight_value`/`weight_unit`) live **only** in `user_profiles` — new,
   nullable columns added by migration `b52d0e4f6a78` on top of the frozen A4
   revision. `users` keeps identity and credentials; `user_profiles` keeps the
   person. The profile row is provisioned lazily on first read so
   `created_at`/`updated_at` describe the profile record itself.
3. Measurements are stored as **value+unit pairs** and convert to metric only
   at read time for consumers (`canonical_height_cm` / `canonical_weight_kg`
   in `app/services/profile_service.py`). No canonical value is stored, so a
   unit change can never orphan a number.

## Consequences

- No sync job, no dual-write, no drift: renaming in one place renames
  everywhere, and contract tests assert the two keys stay identical.
- Credential rotation, logout, and password change never touch profile rows
  and profile edits never touch credential columns — the auth/profile
  separation is structural, not conventional.
- Clients that only know the A3 `display_name` key keep working; clients that
  prefer `name` get the same value.
- Cost: the `name`/`display_name` mismatch `422` is a deliberate friction —
  one value, one key per request — documented in `docs/api/profile.md`.
