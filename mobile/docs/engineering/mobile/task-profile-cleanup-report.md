# Task: Profile cleanup — card layout, gender options removal, password hint removal

## Summary

Three cleanup tasks on the mobile app:

1. **Profile summary card**: make the card compact and minimal — one compact
   label/value row per field, label on the start side, value on the end side,
   separated by a thin divider, no empty vertical padding.

2. **Gender options**: remove the choices «سایر» (other, `other`) and
   «ترجیح می‌دهم نگویم» (prefer not to say, `prefer_not_to_say`) from the
   profile edit screen and the sign-up / onboarding form.

3. **Password hint**: remove the helper text «۸ تا ۱۲۸ کاراکتر» from the
   change password screen, keep the length validation (8–128 chars) and keep
   the error message shown only when the input is invalid.

No backend API contract change was made. Existing users who already have a
removed gender value are shown an empty field with the normal «انتخاب کنید»
(choose) hint, so they can pick a valid option again; the stored server value
is never modified.

## Files changed

### Mobile app (`mobile/`)

- `lib/features/profile/profile_validators.dart`
  - Removed `other` and `prefer_not_to_say` from `ProfileValidators.genders`.
- `lib/features/profile/profile_edit_screen.dart`
  - `_genderLabel`: dropped the `other` / `prefer_not_to_say` cases.
  - `initState`: if the stored profile gender is a removed value, `_gender`
    is set to `''` so the field renders empty with the «انتخاب کنید» hint.
  - Gender chip row renders the «انتخاب کنید» hint when no gender is selected.
- `lib/features/onboarding/onboarding_screen.dart`
  - `_genderLabel`: dropped the `other` / `prefer_not_to_say` cases.
  - The gender chip row now shows only the two remaining options.
- `lib/features/profile/change_password_screen.dart`
  - Removed `helperText: l10n.authPasswordHelper` from the new-password field.
- `lib/features/profile/profile_screen.dart`
  - `_row`: replaced the label-above-value column with a compact `Row` —
    label on the start side, value on the end side, separated by a thin
    `VerticalDivider`. Removed the per-row empty vertical padding.
- `lib/core/network/profile_dtos.dart`
  - Updated the `gender` field comment to the two remaining contract values.
- `lib/l10n/app_fa.arb`
  - Removed `authPasswordHelper`, `genderOther`, `genderPreferNotToSay`.
- `test/profile_validation_test.dart`
  - Updated the `gender` group to the two remaining values.
- `test/profile_screens_test.dart`
  - Updated the onboarding gender test (one expectation removed).
- `test/onboarding_controller_test.dart`
  - Updated the «unknown gender never passes validation» test: `other` is no
    longer accepted.

### Docs

- `docs/engineering/mobile/task-profile-cleanup-report.md` (this file)

## Packages added

None.

## Commands run (inside `mobile/`)

| Command | Result |
|---|---|
| `dart format --set-exit-if-changed .` | pass (3 files formatted) |
| `flutter analyze` | pass — no issues |
| `flutter test` | pass — 339/339 tests green |
| `flutter build apk --debug -t lib/main.dart` | pass — `build/app/outputs/flutter-apk/app-debug.apk` |

## Test results

- All 339 tests pass, including the profile screen tests that assert the
  profile fields render in Persian digits with a Jalali date, the gender
  chips render only the two remaining options, and the change password
  screen builds without the helper text.
- `flutter test` summary: `+339 -0`, all tests passed.

## Decisions / notes

- **No backend change**: the gender enum is now `female`/`male` on the app
  side; the backend contract is untouched. An existing user whose stored
  gender is a removed value keeps that value on the server — only the app UI
  changed (empty field + choose hint).
- **RTL**: the compact card row uses `Row`, which respects the ambient
  `Directionality`; label stays on the start side, value on the end side.
- **Min text 16 sp / tap target 56 dp**: label is `AppTypeScale.small`
  (16 sp), value is `AppTypeScale.bodyMedium` (18 sp); the tappable chips and
  buttons already meet the 56 dp tap target.
- **Password validation** (8–128 chars) is unchanged: enforced by
  `AuthValidators.password` before the PATCH and by the server. The helper
  text displayed under the new-password field is removed; the inline error
  is still shown in Farsi only when the input is invalid (as before).
