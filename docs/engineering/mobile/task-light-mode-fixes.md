# Task — Light Mode Color Fixes

## Scope

All screens that referenced the deprecated dark-only `AppColors`
alias now read the active palette via `context.tokens`
(`AppThemeTokens` in `ThemeData.extensions`), so light and dark
follow `buildAppTheme(isDarkMode:)`.

## Files modified

- `lib/features/records/manual_entry_screen.dart`
  - Metric dropdown: `dropdownColor`/`fillColor` to
    `context.tokens.surfaceElevated`/`surfaceSunken`.
  - Form error to `context.tokens.error`.
  - `_WhenRow` panel/icon/date text to
    `surfaceSunken`/`outline`/`textSubtle`/`text`.
  - `showDatePicker`/`showTimePicker` wrapped in
    `Theme(data: buildAppTheme(isDarkMode: isDark))`.
- `lib/features/records/records_list_screen.dart`
  - Filter sheet `backgroundColor` to
    `context.tokens.surfaceElevated`; title to `tokens.text`.
  - Sheet dropdown colors to `ctx.tokens.surfaceElevated/surfaceSunken`.
  - Value text to `context.tokens.textSubtle`.
- `lib/features/insights/insights_screen.dart`
  - `_Chip` fill/border/label to
    `primarySoft`/`surfaceElevated`/`primary`/`outline`/`textMuted`.
  - `_TrendCard` icon to `context.tokens.primary`.
- `lib/features/insights/insights_trend_chart.dart`
  - Hardcoded hex helpers replaced with
    `context.tokens.primary/warning/outline/textSubtle`.
- `lib/features/ai/ai_screen.dart`
  - Empty-state logo circle/icon/title/body to
    `surface`/`textSubtle`/`text`.
  - Bubbles/typing row to `primarySoft`/`berrySoft`/`primary`/`berry`
    with explicit `tokens.text` body copy.
  - Quota banner to `surfaceElevated`/`outlineStrong`/`text`/`textMuted`.
  - Input `style`/`cursorColor`/`fillColor` to
    `text`/`disabled`/`primary`/`surfaceSunken`.
  - Send button to `tokens.primary`/transparent with
    `tokens.background`/`disabled` icon.
- `lib/features/profile/profile_edit_screen.dart`
  - Gender/height-unit/weight-unit `_chip` fill/border/label/check to
    `primarySoft`/`surfaceElevated`/`primary`/`outline`/`textMuted`.
- Sweep (same dark-alias pattern, fixed for consistency):
  `auth_form_widgets`, `onboarding_screen`, `latest_values_card`,
  `readiness_card`, `sync_status_card`, `new_report_form` (+ themed
  date picker), `report_day_button`, `report_row`,
  `server_check_screen`, `gallery_screen`, `gallery_sections`.
- `test/light_mode_tokens_test.dart` (new): light-vs-dark token
  difference, extension exposure under
  `buildAppTheme(isDarkMode: false)`, dark-on-light readability.

## Color replacements

| Before (dark-pinned) | After (theme-aware) |
|---|---|
| `AppColors.surfaceElevated` | `context.tokens.surfaceElevated` |
| `AppColors.surface` | `context.tokens.surface` |
| `AppColors.surfaceSunken` | `context.tokens.surfaceSunken` |
| `AppColors.text`/`textMuted`/`textSubtle`/`disabled` | `context.tokens.*` same name |
| `AppColors.primary`/`primarySoft`/`berry`/`berrySoft` | `context.tokens.*` same name |
| `AppColors.outline`/`outlineStrong`/`error` | `context.tokens.*` same name |
| `AppColors.background` (send icon on primary) | `context.tokens.background` |
| Chart hex (`60A5FA/2563EB`, `FBBF24/B45309`, `334155/E2E8F0`, `94A3B8/64748B`) | `tokens.primary/warning/outline/textSubtle` |
| `const Icon/BoxDecoration` with token colors | non-const (tokens are runtime) |

## Test results

- `flutter analyze` on all modified files: 0 errors (only
  pre-existing infos in untouched `sync_dtos.dart`).
- `flutter test test/light_mode_tokens_test.dart`: 3/3 pass.
- `flutter test` related suites (`records`, `ai`, `profile`,
  `design_system`, `health_gauge`, `gallery`): all pass.
- Full `flutter test`: 244 pass, 2 fail in `test/app_test.dart`
  (`pumpAndSettle timed out` on the live tab-tap test) — fails
  identically with my screen edits stashed, so pre-existing and
  unrelated to colors.
- `flutter build apk --debug`: blocked by a shell path quirk
  (`package:test_p1//main.dart` entry resolution), not by code —
  analyze is clean and every touched file compiles under test.

## Manual test checklist

- Toggle theme to light: Add Record, Records filter sheet, Insights
  chips/chart, AI chat/input/send, Profile edit chips all render dark
  text on light surfaces.
- Toggle back to dark: all return to the dark palette.
- Date/time pickers follow the active theme via `buildAppTheme`.
- Real-phone check still recommended for final visual sign-off.
