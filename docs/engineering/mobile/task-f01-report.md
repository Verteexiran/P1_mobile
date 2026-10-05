# F01 report — App skeleton, dark theme, Farsi/RTL, design system, navigation

No backend calls. This task builds the frame everything else goes into.

## Files created

### Entry point and app
- `mobile/lib/main.dart` — slim entry point, delegates to `app/app.dart`.
- `mobile/lib/app/app.dart` — `TestP1App` (MaterialApp.router), `main()`,
  and the `routerProvider` that creates the GoRouter once per container.
  Forces `fa_IR` and `TextDirection.rtl` via `builder`.
- `mobile/lib/app/constants.dart` — `AppConfig.appName` (the single rename
  point), `AppConfig.locale` = `Locale('fa','IR')`,
  `AppConfig.textDirection`, and `AppRoutes`.
- `mobile/lib/app/router.dart` — `createRouter({includeDevRoutes, initialLocation})`.
  Five tabs inside a `StatefulShellRoute.indexedStack` (each tab keeps its
  own stack). The debug gallery route is added only when `includeDevRoutes`
  is true. An `errorBuilder` renders a calm Farsi "page not found" screen
  instead of Flutter's red error page.
- `mobile/lib/app/app_shell.dart` — the bottom navigation. `AppShell.destinations`
  (index, path, icons), `AppShell.labelFor(context, index)` for the Farsi
  labels, and a 72 px `NavigationBar`.

### Core
- `mobile/lib/core/utils/persian_numbers.dart` — `PersianNumbers.toPersian`,
  `digits`, `format`. Latin digits go in, Persian digits come out. Grouping
  and decimal separators are the Persian ones.
- `mobile/lib/core/utils/jalali_dates.dart` — `JalaliDates.date`, `.long`,
  `.dateTime`, `.fromIso`. UTC `DateTime` in, Jalali string out.
- `mobile/lib/core/errors/app_failure.dart` — `AppFailure` and `AppErrorCode`.
  Carries `error.code` and `error.request_id` from the frozen envelope
  (ADR-0001), maps each of the nine backend codes plus the two transport
  failures to a Farsi message. Unknown codes collapse to `unknown`, so a new
  backend code can never blank the UI. The raw English `message` is never
  stored or shown.

### Design system
- `mobile/lib/design_system/tokens.dart` — `AppColors`, `AppRadii`,
  `AppSpacing`, `AppMotion`, `AppTypeScale`, `AppSizes`. Exactly the palette
  from the task, dark version. Sun yellow is deliberately absent.
- `mobile/lib/design_system/theme.dart` — `AppTheme.dark`. Dark only; no light
  theme is provided, because the surface palette is built for dark.
- `mobile/lib/design_system/components/app_button.dart` — primary / secondary /
  text, min height 64, radius 16, loading state that blocks taps.
- `.../app_card.dart` — radius 20, 1 px outline.
- `.../app_text_field.dart` — radius 12, primary border plus a 4 px soft ring
  on focus, inline coral error that never blocks typing.
- `.../app_progress_bar.dart` — 8 px, leaf fill on a sunken track, eased.
- `.../status_pill.dart` — icon + word + colour, 999 px pill, five tones.
- `.../friendly_error.dart` — coral soft box, icon, Farsi sentence, retry.
- `.../empty_state.dart` — icon plus an inviting Farsi sentence.
- `.../app_scaffold.dart` — dark background, safe areas, optional app bar
  and bottom bar.
- `mobile/lib/design_system/gallery/gallery_sections.dart` — the gallery body:
  colours, type scale, buttons, cards, inputs, feedback, empty state, and the
  formatters.

### Features
- `mobile/lib/features/home/home_screen.dart`
- `mobile/lib/features/insights/insights_screen.dart`
- `mobile/lib/features/ai/ai_screen.dart`
- `mobile/lib/features/reports/reports_screen.dart`
- `mobile/lib/features/profile/profile_screen.dart`
- `mobile/lib/features/dev_gallery/gallery_screen.dart` — debug-only frame
  around `GallerySections`.

### Localization
- `mobile/lib/l10n/app_fa.arb` — every UI string, Farsi only.
- `mobile/lib/l10n/l10n.dart` — `context.l10n` extension and a re-export.
- `mobile/l10n.yaml` — gen-l10n config, output to `lib/l10n/gen/`.
- `mobile/lib/l10n/gen/app_localizations.dart`,
  `mobile/lib/l10n/gen/app_localizations_fa.dart` — generated, committed so a
  fresh clone builds without running the generator first.

### Assets
- `mobile/assets/fonts/Vazirmatn-Regular.ttf` (400)
- `mobile/assets/fonts/Vazirmatn-Medium.ttf` (500)
- `mobile/assets/fonts/Vazirmatn-Bold.ttf` (700)

Downloaded from the Vazirmatn project (v33.003) via jsDelivr. Bundled in
`pubspec.yaml`; nothing is fetched at runtime.

### Tests
- `mobile/test/app_test.dart` — RTL, the five tabs, tab tap targets, locale.
- `mobile/test/design_system_test.dart` — every component's size, radius,
  colour and states; the token palette; the text-size floor.
- `mobile/test/core_test.dart` — Persian digits, Jalali dates, error mapping.
- `mobile/test/gallery_test.dart` — the gallery route exists only in debug,
  and the gallery shows every component in more than one state.

## Files changed
- `mobile/pubspec.yaml` — added the five packages, the Vazirmatn font family,
  and `generate: true`.
- `mobile/pubspec.lock` — resolved.
- `mobile/README.md` — replaced the F00 demo text with the app shape, the
  gallery instructions, and the five tab labels to look for on the phone.
- `docs/engineering/mobile/task-f01-report.md` — this file.

## Files deleted
- `mobile/test/widget_test.dart` — the F00 counter smoke test; it tested a
  widget that no longer exists. Replaced by the four test files above.
  (`mobile/lib/main.dart` was replaced, not removed.)

## Packages added
Only the five named by the task:
- `flutter_riverpod` 3.4.3
- `go_router` 18.0.2
- `flutter_localizations` (sdk)
- `intl` 0.20.3
- `shamsi_date` 1.1.1

`cupertino_icons` and `flutter_lints` were already in the F00 template and
are untouched. No code generation (no build_runner, no freezed); gen-l10n is
Flutter's own ARB generator, not a Dart codegen dependency.

## Commands run (all inside `mobile/`, PowerShell)

### Gates (rules.md §12)
1. `dart format --set-exit-if-changed .`
   → `Formatted 32 files (0 changed) in 0.12 seconds.` — exit 0 — PASS.
2. `flutter analyze`
   → `No issues found! (ran in 4.0s)` — PASS.
3. `flutter test`
   → `00:01 +42: All tests passed!` — PASS.
4. `flutter build apk --debug`
   → `Built build\app\outputs\flutter-apk\app-debug.apk` (19.9 s) — PASS.

### Other
- `flutter pub add flutter_riverpod go_router intl shamsi_date` — 16
  dependencies changed.
- `flutter gen-l10n` — generates `lib/l10n/gen/` from `app_fa.arb`.
- `dart format .` — run during development, clean at the end.

## Test results

42 tests, all passing.

| File | Tests | Covers |
|---|---|---|
| `app_test.dart` | 5 | `Directionality.of(context) == rtl`, locale is `fa_IR`, five `AppShell.destinations` with Farsi labels and real routes, every tab reachable, every tab ≥ 56 px wide and tall, app name is the single constant |
| `design_system_test.dart` | 21 | AppButton ≥ 64 px in all three variants, radius 16, loading blocks taps, disabled colour; AppCard radius 20 + 1 px outline; AppProgressBar 8 px with a success fill on a sunken track, value clamped; StatusPill icon + text; FriendlyError icon/message/retry and gentle coral; EmptyState; AppTextField radius 12 + primary focus ring; AppScaffold; the full token palette; the 14 px text floor; the 240/120 ms motion pair |
| `core_test.dart` | 9 | Persian digit conversion, idempotence, grouping, `0`; Jalali `date`/`long`/`dateTime`/`fromIso`; ISO-8601 UTC preserved in storage; all nine backend error codes mapped to Farsi; unknown code falls back; `request_id` never leaks into a message |
| `gallery_test.dart` | 6 | `/dev/gallery` in the route table with dev routes, absent without; the five tab paths always present; a release router cannot reach the gallery and shows the Farsi not-found screen instead; the gallery shows each component in ≥ 2 states; the gallery is RTL |

## Problems hit and fixed

1. **Vazirmatn download.** Fetched the three weights from
   `cdn.jsdelivr.net/gh/rastikerdar/vazirmatn@v33.003/fonts/ttf/`. All three
   arrived (122–123 kB each). No fallback to a manual download was needed.
2. **`fa` vs `fa_IR`.** gen-l10n emits `supportedLocales = [Locale('fa')]`
   from an arb with `"@@locale": "fa"`, so `Localizations.localeOf` reported
   `fa` and the task's `fa_IR` was not observable. Renaming the arb to
   `app_fa_IR.arb` made gen-l10n demand a base `app_fa.arb` fallback, which
   would mean two copies of the same strings. Fixed by keeping
   `app_fa.arb` and declaring `supportedLocales: [AppConfig.locale]` in
   `app.dart`; the generated delegate matches on language code, so
   `fa_IR` resolves and `localeOf` now reports `fa_IR`.
3. **PowerShell mangled the Farsi in a test file.** A
   `Get-Content -Raw | Set-Content` round-trip re-encoded the UTF-8 and turned
   every Farsi literal into mojibake. The file was deleted and rewritten,
   and the assertions now read their expected strings from
   `context.l10n` instead of embedding literals. `dart format`,
   `flutter analyze` and the test suite all agree the tree is clean UTF-8 now.
4. **`pumpAndSettle` timed out** in three tests. A `CircularProgressIndicator`
   (loading button) and a focused `TextField` (blinking cursor) animate
   forever, so the tree never settles. Those tests pump a fixed duration
   instead.
5. **Flutter's red error page** appeared when the release router was sent to
   `/dev/gallery`. That is a jarring screen for a health app. Added an
   `errorBuilder` that renders a calm Farsi "page not found" screen with a
   "back to home" button. The URL itself is never rendered.
6. **`AppButton` label colour was not observable.** The style was applied by
   a surrounding `DefaultTextStyle.merge`, so `Text.style` was null and a
   disabled button's dimmed colour could not be asserted. The style is now
   set on the `Text` itself.
7. **Persian decimal separator.** `NumberFormat(pattern, 'fa')` uses `٫` (U+066B),
   not `.`. The first test expected a Latin point. Kept the Persian separator
   and corrected the test and the doc comment, since it is what a Farsi user
   expects to read.
8. **`home` appears twice** (nav label and app bar title). The tab-label
   assertions are now scoped to descendants of the `NavigationBar`.

## Warnings

- Gradle prints Java native-access warnings (`net.rubygrapefruit...`,
  `--enable-native-access`) — cosmetic, same as F00, build succeeds.
- `flutter pub` notes 5 packages with newer versions incompatible with the
  current constraints (`cupertino_icons`, `flutter_lints`, `lints`,
  `material_color_utilities`, `test_api`) — all transitive or template
  packages, none from this task's list. Not upgraded.
- `flutter analyze` excludes `android/**` and `ios/**` (from the F00
  `analysis_options.yaml`); no native code was touched.

## Decisions

1. **Vazirmatn for everything, not just body.** The task says so, and
   Atkinson Hyperlegible has no Farsi glyphs. `AppTypeScale.fontFamily` is
   the single `Vazirmatn` family used by both the `TextTheme` and every
   component style. A Latin fallback is not configured, so a missing glyph
   would be visible rather than silently substituted.
2. **The router is a Riverpod provider, not a top-level final.** A
   `final GoRouter appRouter = ...` at library scope would survive
   `tearDown` between tests and leak navigation state. The provider also
   gives tests a clean way to install a release-shaped router.
3. **`createRouter` takes `includeDevRoutes` explicitly** instead of reading
   `kDebugMode` inside. The call site (`routerProvider`) passes `kDebugMode`,
   so the running app behaves as specified, but tests can build a
   release-shaped router to prove the gallery route is absent. This is what
   the "gallery exists only in debug" test actually checks.
4. **The ARB is `app_fa.arb`, not `app_fa_IR.arb`.** See problem 2. One file,
   one source of truth, and `fa_IR` is still what the app reports.
5. **`AppFailure` was built now, not later.** rules.md §5 requires every
   `error.code` to be mapped to Farsi. Building the mapping alongside the
   Farsi strings means a later task can never ship a raw English backend
   message. Only `code`, `request_id`, `status` and detail *field names* are
   kept; detail messages are dropped because they are English server text.
6. **The gallery is a `design_system/` concern, not a `features/` one.** It
   is reachable only in debug, so it is not a product feature. The screen
   frame lives in `features/dev_gallery/` because that is where the route
   points; the reusable section list lives next to the components it shows.
7. **Colour swatch names in the gallery are Latin.** They are code
   identifiers, not UI copy, and the screen exists to inspect the palette.
   Every real UI string on that screen comes from the ARB.
8. **No `AppTextField` on the Insights/AI/Reports/Profile placeholders.**
   Home carries a live input only so the foundation can be verified on a
   real device; a later task replaces that body with the real dashboard.
9. **`MainActivity.kt`, manifests and gradle were not touched.** The F00
   mirror configuration in `settings.gradle.kts` still works and is what
   made gate 4 pass.

## Scope

F01 only. No backend calls, no repository or data-source layer, no
`flutter_secure_storage`, no auth, nothing in `backend/`. Stopping here.

## Git

- Commit: `F01: foundation` — the mobile app skeleton, design system,
  localization, navigation, gallery, tests and this report.
- Build output (`mobile/build/`, `.dart_tool/`, `local.properties`) stays
  git-ignored. A temporary test log was deleted before the commit.
