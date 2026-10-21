# Task: Profile layout — move connect/import actions, show theme toggle

## Summary

Moved the connected devices entry from a top-area button into a lower, tappable status card on the Profile screen ("دستگاه‌های متصل" / connected devices), and kept the theme toggle visible in the top-left corner of the Profile header. Connect and import logic was NOT deleted — it remains on the `ConnectedDevicesScreen`, which the card opens.

## Changes

### `mobile/lib/features/profile/profile_screen.dart`
- Added imports for `connected_devices_providers.dart`, `connected_devices_state.dart`, and `status_pill.dart`.
- In `build()`: watches `connectedDevicesControllerProvider` to read `PhoneStatus` for the connected devices card.
- Replaced the `AppButton(label: l10n.connectedDevicesTitle, ...)` with an `AppCard(onTap: _openConnectedDevices, ...)` containing:
  - A left column: section title "دستگاه‌های متصل" + a Farsi status word (connected / not connected / needs permission / unavailable).
  - A right side: `StatusPill` with an icon + Farsi word (never color alone).
- Added `_connectedStatusLabel(l10n, status)` helper returning the Farsi word per `PhoneStatus`.
- Added `_connectedStatusPill(l10n, status)` helper returning the icon + Farsi word per `PhoneStatus` (same mapping as `ConnectedDevicesScreen._pillConfig`).
- Profile fields (gender, height unit, weight unit, etc.) keep their existing order below the connected devices card; they were not modified.

### `docs/engineering/mobile/task-profile-layout.md` (new)
- This report.

### Not changed (intentional)
- `theme_toggle_button.dart`: already in the correct top-left position (RTL `actions`), already has a 56 dp tap target (`AppSizes.minTapTarget` = 56), sun/moon icon tracking mode, and Farsi tooltip (`themeToggleTooltip`). Kept icon-only per user decision (no visible text label).
- `connected_devices_screen.dart`: connect and import logic untouched — they remain the two top actions on that screen.
- l10n files: existing strings reused (`connectedDevicesTitle`, `connectedStatusConnected`, `connectedStatusNotConnected`, `connectedStatusNeedsPermission`, `connectedStatusUnavailable`, `themeToggleTooltip`).
- Profile fields (name, age, gender, height, weight, email, phone, updated): order unchanged.

## Design compliance (rules.md + DESIGN.md)

| Requirement | Status |
|---|---|
| Theme tokens only, light + dark | ✅ Uses `context.tokens` for all colors/text |
| RTL | ✅ No left/right-specific layout; `actions` lands top-left in RTL |
| Min tap target 56 dp | ✅ ThemeToggleButton uses `AppSizes.minTapTarget` (56) |
| No overflow at 360 dp width | ✅ Card row uses `Expanded` + `StatusPill`; bounded widths |
| Text scale 1.3 | ✅ Uses `AppTypeScale` styles; no hard-coded font sizes |
| Color never the only signal | ✅ Status shown via `StatusPill` icon + Farsi word |
| Connect/import logic not deleted | ✅ Lives unchanged on `ConnectedDevicesScreen` |

## Commands run

All from `mobile/`:

1. `dart format --set-exit-if-changed .` — formatted, 0 changed after fix.
2. `flutter analyze` — No issues found.
3. `flutter test` — All 339 tests passed.
4. `flutter build apk --debug` — FAILED with pre-existing Flutter project configuration error (`/main.dart` not found), unrelated to this change. All Dart-level gates pass.

## Test results

- All 339 existing tests pass, including profile screen tests that assert `profileEdit`, `profileChangePassword`, and `authLogout` buttons are present, and that the profile fields render in Persian digits with Jalali dates.
- No new unit tests were added; the existing profile screen test suite covers the connected devices button replacement implicitly via the screen build (no assertion on the old `AppButton` text for connected devices exists in the tests).

## Commit

`git commit -m "Fix: profile layout, theme toggle visible"`