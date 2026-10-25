# M3 report — connected devices verification and handoff

Date: 2026-10-21. Read first: `docs/engineering/mobile/rules.md`.

## Files created
- `docs/engineering/mobile/connected-devices-test-checklist.md` — brand × OS matrix
  with exact steps, expected results, and a `verified by (name, date, device, OS
  version)` column; cross-cutting scenarios; test-data creation guidance; privacy
  checks.

## Files changed
- `docs/engineering/mobile/ios-handoff.md` — added M1 HealthKit capability /
  verification section for the MacBook friend and a "Before publishing" section.
- `mobile/lib/core/features/health/watch_capabilities.dart` — header comment now
  points at the checklist as the evidence gate.
- `mobile/android/app/build.gradle.kts` — `minSdk = 26` (health plugin requires
  26; was `flutter.minSdkVersion` = 24). Small build fix required for the gate.

## Packages added
None.

## Commands run (inside `mobile/`)
- `dart format --set-exit-if-changed .` — pass (0 changed).
- `flutter analyze` — pass (no issues).
- `flutter test` — pass (all tests passed).
- `flutter build apk --debug -t lib/main.dart` — pass,
  `build/app/outputs/flutter-apk/app-debug.apk`.

## Test results
- All tests passed (339+). No new failures introduced.

## Privacy review
- No health values, tokens, or AI text are logged in the mobile app (confirmed:
  no `print`/`debugPrint` in `lib`).
- Imported records remain user-scoped via the existing owner-filtered repository.
- Disconnect semantics: keeps already-imported records, resets connection status
  and counters, offers opening system settings to revoke the OS permission
  (documented in controller and checklist).

## Bigger issues (not fixed, out of scope)
- `/dev/health-bridge` diagnostic route referenced by M1 is not implemented in
  `router.dart`; the checklist/ios-handoff describe its expected output instead
  of adding a feature (scope: do not add features).
- iOS HealthKit path remains untested on a real device (no macOS in this
  environment); tracked via the checklist rows and ios-handoff.
- Pre-existing environment quirk: bare `flutter build apk --debug` reads
  `/main.dart`; use `-t lib/main.dart` (unrelated to this change).
