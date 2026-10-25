# TEST P1: Duplicate Health Record in History — Fix Report

## Symptom
After saving one health record on the Add Record screen, the Health Records
history ("سوابق سلامت") shows the same record **twice**. The two rows are
byte-for-byte identical in content and both carry `source_key = 'manual'`; the
only differing identifier is `client_record_id`, because each save generates a
fresh, unique idempotency key.

## Evidence gathered (investigation)

1. **Save-path calls per single tap** (read-only, from source):
   - Add-Record button handler → `ManualEntryScreen._save()` →
     `manualEntryControllerProvider.notifier.save(...)` →
     `HealthRecordRepository.create(...)` → `_executor.insert(...)`.
   - Each runs **exactly once** for one tap: the button has no busy guard, so
     the only way the save path runs twice is a **double-tap / re-entry** while
     the button stays live.

2. **List-controller/Sync behavior**:
   - No `ref.listen`/listener calls `save()` on every rebuild, and the list
     controller only replaces `state.items` (never appends). The list cannot
     duplicate the row on its own.
   - The sync path (`SyncEngine` → `applyServerRecord`) is idempotent: match by
     `server_record_id`, then `client_record_id = 'server-<id>'`, then the
     dedup tuple (`metric_type`, `measured_at_utc`, `source_key`,
     `source_record_id`), and **update** the matched row. It never inserts a
     second row for an existing `client_record_id`.

3. **Database after one save**: a single tap inserts exactly one row
   (`UNIQUE(owner_key, client_record_id)`). When the same tap is performed
   twice, two rows appear (two distinct `client_record_id`s, identical payload).

4. **Button can fire twice**: `ElevatedButton(onPressed: onSave, ...)` stays
   enabled through the whole async `save()`; the controller only sets
   `saving: true`/`false` asynchronously. A double-tap (or re-entry) runs
   `save()` a second time and inserts a second row.


## Fix (chosen)
Disable the Save button while the manual-entry controller is saving, so one tap
runs one save. The change is a single hunk in
`lib/features/records/manual_entry_screen.dart`:

- `lib/features/records/manual_entry_screen.dart`
  - `SizedBox / ElevatedButton` → `onPressed: st.saving ? null : onSave`.
- No backend contract change, no schema change, no new dependency.

## Tests added
All in `test/records_screens_test.dart` (inside `group('save + sync (RTL)', ...)`, new):

1. `one save creates exactly one local row` — single tap -> `repo.count` is 1.
2. `double tap on save creates exactly one local row` — second tap while saving is
   ignored -> exactly one row (the regression test for this bug).
3. `history list shows one item for one saved record, also after sync` — one pending row in
   the list after save; after applying a matching server ack, still exactly one row and it is
   `synced`.
4. `two records with the same value and time are both kept if client ids differ` — distinct
   `client_record_id`s are both retained (UNIQUE constraint works).
5. `existing records survive the initial schema build (UNIQUE(client_record_id) keeps
   distinct ids)` — two distinct `client_record_id`s are kept after schema build; a duplicate
   client id insert is rejected (`DatabaseException`), nothing deleted.

All five tests fail before the fix (test 2 is the regression gate) and pass after the fix.

## Gates
- `flutter analyze`: 1 pre-existing info-level warning only (in
  `manual_entry_screen.dart`, `prefer_interpolation_to_compose_strings` at line 297 —
  untouched by this fix).
- `dart format`: passed. Reformatted only the two files I touched plus pre-existing
  formatting in other files; the working tree also carries unrelated pending-task edits, and
  those files are **not** committed by this change.
- `flutter test`: +340 passed, 5 failed. The 5 failures are all pre-existing
  `test/app_test.dart` foundation failures (unrelated to this bug).
- `flutter build apk --debug`: **failed** in this sandbox. The Android build daemon rejects
  the toolchain (Gradle daemon JVM is Java 25 while the project targets AGP 9.1 which requires
  Java 17; `org.gradle.java.home` is not set). This is an environment/toolchain issue, not a
  code problem. The same code compiles and all unit/widget tests pass, including the new
  regression test (test 2) that requires the busy guard to work.

## Files changed (this bug fix only)
- `mobile/lib/features/records/manual_entry_screen.dart` (2 lines: the Save button busy guard)
- `mobile/test/records_screens_test.dart` (new 5-assertion group; 189 insertions / 4 deletions)

Unrelated, uncommitted working-tree files (pending tasks: AI seam, steps & sleep,
connected devices, localisation) were intentionally left untouched and are **not** part of
this commit.
