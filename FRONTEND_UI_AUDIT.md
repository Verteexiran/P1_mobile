# FRONTEND_UI_AUDIT.md
Comprehensive frontend architecture & UI audit for the Test-P1 mobile application (Flutter).
**Analysis-only task. No project files were modified.**

## 1. Project Architecture Investigation

### Frontend Framework and Version
- **Framework:** Flutter (Dart SDK `^3.13.5` per `pubspec.yaml`). **Language:** Dart.
- **Package manager:** `pub` (Flutter), dependencies in `mobile/pubspec.yaml`.
- **App name:** `test_p1` / display name `Test-P1`.

### Build Tools and Development Environment
- Flutter SDK (constraint `^3.13.5`). `flutter_lints: ^3.0.0` for linting.
- Dev tooling: `flutter_launcher_icons`, `flutter_native_splash`, `sqflite_common_ffi`.
- Android (`android/`) and iOS (`ios/`) native wrappers under `mobile/`.

### Main Application Entry Points
- `mobile/lib/main.dart` — `void main() => app.main();`
- `mobile/lib/app/app.dart` — `TestP1App` root `ConsumerStatefulWidget`; builds `MaterialApp.router`, wires Riverpod `ProviderContainer`, GoRouter, theme controller, sync lifecycle, RTL `Directionality`.
- `mobile/lib/app/router.dart` — `createRouter(...)` builds `GoRouter` with auth routes, `StatefulShellRoute` tab shell, dev-only routes, session-gate redirect.

### Routing Solution and Route Structure
- **Router:** `go_router: ^18.0.2`. Route constants in `mobile/lib/app/constants.dart` (`AppRoutes`).
- **Auth routes (signed-out only):** `/auth/welcome` (WelcomeScreen), `/auth/signup` (SignUpScreen), `/auth/verify` (OtpScreen), `/auth/login` (LoginScreen).
- **Protected shell (`StatefulShellRoute`, bottom-nav tabs):** `/home` (HomeScreen), `/insights` (InsightsScreen), `/ai` (AiScreen), `/reports` (WeeklyReportScreen), `/profile` (ProfileScreen).
- **Nested `/home` branch:** `/home/records` (RecordsListScreen), `/home/records/new` (ManualEntryScreen).
- **Standalone protected:** `/onboarding` (OnboardingScreen), `/auth/profile-load-error` (_ProfileLoadErrorScreen).
- **Debug-only (kDebugMode):** `/dev/gallery` (GalleryScreen), `/dev/server-check` (ServerCheckScreen).
- **Fallback:** `_RouteNotFoundScreen`.

Route navigation: shell uses `StatefulShellRoute` (each tab keeps stack/scroll). Auth/profile flows use `context.go(...)` and `Navigator.push(MaterialPageRoute)` for modals.

### State Management Solution
- **Primary:** `flutter_riverpod: ^3.4.3` (NotifierProvider, Provider, FutureProvider).
- Providers per feature/controller: `sessionControllerProvider`, `themeControllerProvider`, `loginProvider`, `dashboardControllerProvider`, `insightTrendControllerProvider`, `onboardingProvider`, `recordsListControllerProvider`, `syncControllerProvider`, `aiChatControllerProvider`.
- Root uses `UncontrolledProviderScope` with manually created `ProviderContainer` (`main.dart`).
- Local persistence: `flutter_secure_storage: ^11.2.0` (tokens/theme); `sqflite: ^2.4.4+1` + `path_provider` (local health records).

### Styling Architecture
- **Theme:** Material 3 (`useMaterial3: true`) via `design_system/theme.dart` `buildAppTheme(isDarkMode)`.
- **Design tokens:** `design_system/tokens.dart` — `AppThemeTokens` (`ThemeExtension<AppThemeTokens>`) via `ThemeData.extensions`, read as `context.tokens`. Light + dark palettes (default dark).
- Font family: `Vazirmatn` (400/500/700) in `pubspec.yaml` `fonts`, assets in `mobile/assets/fonts/`.
- RTL: Farsi-only, `TextDirection.rtl`, `Directionality` wrapper in `TestP1App.build`, `locale = Locale('fa', 'IR')`.

### Component Architecture
- Feature-based under `mobile/lib/features/<feature>/`.
- Shared design system under `mobile/lib/design_system/` (tokens, theme, components, gallery).
- Core cross-cutting under `mobile/lib/core/` (network, theme, database, errors, utils, features: sync/ai/analytics/devices/health/connected_devices).
- App shell/routing under `mobile/lib/app/`. Localization under `mobile/lib/l10n/` (ARB + generated).

### UI Libraries and Component Libraries
- `flutter/material.dart` (Material Design 3) — only UI framework.
- `cupertino_icons: ^1.0.8` (declared; Material Icons primary via `uses-material-design: true`).
- `fl_chart: ^1.2.0` (charts, insights). `flutter_markdown_plus: ^1.0.12` (Markdown, AI chat). `health: ^13.3.2` (OS health bridge, read-only).

### Icon Libraries
- Material Icons (`Icons.*`) throughout, bundled with Flutter. No custom icon font.

### Typography and Font Configuration
- Single family: **Vazirmatn** (Regular/Medium/Bold), weights 400/500/700.
- `AppTypeScale`: h1 (40/w700), h2 (32/w700), h3 (24/w500), h4 (19/w600), body (18/w400), bodyMedium (18/w500), small (16/w400), smallMedium (16/w500), caption (14/w400).
- Applied globally via `ThemeData.fontFamily = AppTypeScale.fontFamily`. 14 px is the floor (captions only).

### Existing Design Systems or Theme Configurations
- `design_system/tokens.dart` — `AppThemeTokens` (ThemeExtension), `AppColors` (deprecated), `AppRadii`, `AppSpacing`, `AppMotion`, `AppTypeScale`, `AppSizes`.
- `design_system/theme.dart` — `buildAppTheme(...)`, `AppTheme` (light/dark/buildFromTokens).
- `core/theme/theme_controller.dart` + `theme_store.dart` — dark/light persistence via `flutter_secure_storage`.
- Tokens: surfaces, outlines, text (text/textMuted/textSubtle/disabled), primary (Sky), success (Leaf), warning (Amber), danger, error (Coral), berry (AI), scrim.
- Note: `tokens.dart` references "Skylearn tokens adapted to a health app"; Vazirmatn replaced Atkinson Hyperlegible (no Farsi glyphs).

### Important Dependencies Related to Frontend
Key deps: `flutter_riverpod ^3.4.3` (state), `go_router ^18.0.2` (routing), `dio ^5.11.1` (HTTP), `flutter_secure_storage ^11.2.0` (tokens/theme), `sqflite ^2.4.4+1` + `path_provider` (local DB), `intl ^0.20.3` (i18n), `shamsi_date ^1.1.1` (Jalali dates), `fl_chart ^1.2.0` (charts), `flutter_markdown_plus ^1.0.12` (Markdown), `health ^13.3.2` (OS health bridge, read-only).

## 2. How the Frontend Is Structured and How Parts Communicate

```
mobile/lib/
├── main.dart                          # Bootstrap: ProviderContainer + TestP1App
├── app/
│   ├── app.dart                       # TestP1App (MaterialApp.router, theme, RTL, session listener)
│   ├── app_shell.dart                 # AppShell: StatefulShellRoute bottom nav (4 tabs)
│   ├── constants.dart                 # AppConfig (name/locale/RTL), AppRoutes (all route strings)
│   └── router.dart                    # createRouter(): auth routes, shell, dev routes, session gate redirect
├── core/
│   ├── network/
│   │   ├── api_client.dart            # ApiClient (Dio), ApiResult sealed, 401 refresh+retry, error mapping
│   │   ├── api_config.dart            # ApiConfig (baseUrl from --dart-define, headers)
│   │   ├── providers.dart             # tokenStoreProvider, signOutBusProvider, apiClientProvider
│   │   ├── token_store.dart           # TokenStore + SecureTokenStore (flutter_secure_storage)
│   │   ├── auth_dtos.dart, dtos.dart, profile_dtos.dart, sync_dtos.dart  # Hand-written DTOs
│   │   ├── sign_out_bus.dart          # Sign-out event bus
│   │   └── app_failure.dart           # AppFailure sealed + 9 failure subtypes + Farsi messages
│   ├── theme/
│   │   ├── theme_controller.dart      # ThemeController (Notifier<bool>, dark/light)
│   │   └── theme_store.dart           # ThemeStore + SecureThemeStore
│   ├── database/
│   │   ├── local_database.dart        # sqflite local DB
│   │   └── sync_meta_store.dart       # Sync metadata
│   ├── errors/
│   │   └── app_failure.dart
│   ├── features/                      # Cross-cutting core features: ai, analytics, connected_devices, devices, health, sync
│   ├── utils/                         # jalali_dates.dart, persian_numbers.dart, visible_metrics.dart
│   └── constants/
├── design_system/
│   ├── tokens.dart                    # AppThemeTokens + AppColors + AppRadii + AppSpacing + AppMotion + AppTypeScale + AppSizes
│   ├── theme.dart                     # buildAppTheme + AppTheme (light/dark, Material 3)
│   ├── components/                    # app_button, app_card, app_scaffold, app_text_field, app_progress_bar, empty_state, friendly_error, health_gauge, status_pill
│   └── gallery/
│       └── gallery_sections.dart      # Dev-only component gallery
├── features/
│   ├── auth/                          # welcome, login, sign_up, otp screens + controllers/repositories/validators
│   ├── home/                          # dashboard (gauges, latest values), sync status card
│   ├── insights/                      # trend chart screen
│   ├── onboarding/                    # F04 profile onboarding (multi-step)
│   ├── profile/                       # profile, edit, change password, connected devices, theme toggle
│   ├── records/                       # records list (offline), manual entry, catalog, local repository
│   ├── reports/                       # weekly report (loader/domain/presentation)
│   ├── ai/                            # AI chat screen + controller
│   ├── dev_gallery/                   # gallery screen (debug)
│   └── dev_server_check/              # server check screen (debug)
└── l10n/
    ├── app_fa.arb                     # Farsi localization source
    ├── l10n.dart
    └── gen/                           # generated app_localizations*.dart
```

**Communication flow:**
1. `main()` creates a `ProviderContainer`, binds sync lifecycle, runs `TestP1App` inside `UncontrolledProviderScope`.
2. `TestP1App.build` reads `themeControllerProvider`, builds `MaterialApp.router` with `routerConfig: ref.watch(routerProvider)`, wraps body in `Directionality(rtl)`.
3. `routerProvider` creates a `GoRouter` with a redirect function reading `sessionControllerProvider`. On `signedIn`, calls `_enterApp` which loads profile via `profileRepositoryProvider.getProfile()` and routes to `/home` or `/onboarding`.
4. Screens are `ConsumerWidget`/`ConsumerStatefulWidget`, read providers via `ref.watch`/`ref.read`, mutate via `.notifier`.
5. Controllers (Riverpod Notifiers) call Repositories, which call `ApiClient` (Dio) or local DB. `ApiClient` attaches bearer tokens, handles 401 refresh+retry once, maps `DioException` → `AppFailure`.
6. Screens render using `design_system` components (`AppScaffold`, `AppButton`, `AppTextField`, `AppCard`, `StatusPill`, `HealthGauge`, `EmptyState`, `FriendlyError`) + `context.tokens` + `AppTypeScale`.
7. L10n via `context.l10n` (`AppLocalizations`) from generated ARB code; all UI strings localized, backend English messages never shown.


## 3. Complete Frontend File Structure

### `mobile/lib/app/` — Application shell & routing
- `app.dart` — Root `TestP1App`; theme, RTL, localization, router config.
- `app_shell.dart` — `AppShell`: `Scaffold` + `NavigationBar` (72 px height), 4 destinations (home, insights, ai, reports, profile) with `StatefulShellRoute` state preservation.
- `constants.dart` — `AppConfig` (appName, locale fa_IR, RTL) and `AppRoutes` (all route path constants).
- `router.dart` — `createRouter()`: auth routes, shell tabs, dev routes, session-gate redirect, `_ProfileLoadErrorScreen`, `_RouteNotFoundScreen`.

### `mobile/lib/core/` — Cross-cutting core
- `network/` — `api_client.dart` (Dio client + `ApiResult` sealed + 401 refresh/retry), `api_config.dart`, `providers.dart` (tokenStore/signOutBus/apiClient providers), `token_store.dart` (SecureTokenStore), `auth_dto.dart`/`dtos.dart`/`profile_dtos.dart`/`sync_dtos.dart` (hand-written DTOs), `sign_out_bus.dart`, `app_failure.dart` (sealed failure + 9 subtypes + Farsi messages).
- `theme/` — `theme_controller.dart` (ThemeController Notifier<bool>), `theme_store.dart` (SecureThemeStore/InMemoryThemeStore).
- `database/` — `local_database.dart` (sqflite), `sync_meta_store.dart`.
- `errors/` — `app_failure.dart`.
- `features/` — `ai/`, `analytics/`, `connected_devices/`, `devices/`, `health/`, `sync/` — cross-cutting business features with controllers/repositories/DTOs/states.
- `utils/` — `jalali_dates.dart`, `persian_numbers.dart`, `visible_metrics.dart`.
- `constants/` — `visible_metrics.dart`.

### `mobile/lib/design_system/` — Shared design system
- `tokens.dart` — `AppThemeTokens` (ThemeExtension, light/dark palettes), `AppColors` (deprecated), `AppRadii`, `AppSpacing` (base 4), `AppMotion` (240ms/120ms), `AppTypeScale`, `AppSizes`.
- `theme.dart` — `buildAppTheme(isDarkMode)`, `AppTheme` (light/dark/buildFromTokens), full `ThemeData` (colorScheme, textTheme, inputDecorationTheme, navigationBarTheme, etc.).
- `components/` —
  - `app_button.dart` — `AppButton` (primary/secondary/text variants, loading state, 64px min height, radius 16).
  - `app_card.dart` — `AppCard` (radius 20, 1px outline, no shadow, surface color).
  - `app_scaffold.dart` — `AppScaffold` (theme background, SafeArea, optional appBar, horizontal page padding).
  - `app_text_field.dart` — `AppTextField` (radius 12, focus ring, error state).
  - `app_progress_bar.dart` — `AppProgressBar` (8px, pill radius, success fill).
  - `empty_state.dart` — `EmptyState` (icon + title + message + optional action).
  - `friendly_error.dart` — `FriendlyError` (coral soft box, icon, message, retry button).
  - `health_gauge.dart` — `HealthGauge` (ring gauge tile, status colors).
  - `status_pill.dart` — `StatusPill` (999px pill, icon + word, 5 tones).
- `gallery/` — `gallery_sections.dart` (dev-only component gallery for visual QA).

### `mobile/lib/features/` — Feature modules
- `auth/` — `welcome_screen.dart`, `login_screen.dart`, `sign_up_screen.dart`, `otp_screen.dart`, `auth_controller.dart` (SignUp/Login/Otp/Social controllers + states), `auth_repository.dart`, `auth_failure.dart`, `auth_form_widgets.dart` (`IdentifierModeSwitch`, `PasswordField`, `SocialSignInRow`), `auth_validators.dart`, `session_controller.dart` (SessionStatus enum + SessionController), `social_auth_provider.dart`.
- `home/` — `home_screen.dart`, `dashboard_controller.dart`, `latest_values_card.dart`, `sync_status_card.dart`, `metric_bands.dart`, `domain/metric_ranges.dart`.
- `insights/` — `insights_screen.dart`, `insights_trend_chart.dart`, `insight_trend_controller.dart`.
- `onboarding/` — `onboarding_screen.dart`, `onboarding_controller.dart`, `onboarding_store.dart`.
- `profile/` — `profile_screen.dart`, `profile_edit_screen.dart`, `change_password_controller.dart`, `change_password_screen.dart`, `connected_devices_screen.dart`, `profile_controller.dart`, `profile_repository.dart`, `profile_validators.dart`, `theme_toggle_button.dart`.
- `records/` — `records_list_screen.dart`, `manual_entry_screen.dart`, `manual_entry_controller.dart`, `records_catalog.dart`, `records_list_controller.dart`, `records_validators.dart`, `data/` (`health_record_local.dart`, `health_record_repository.dart`, `records_owner.dart`, `records_providers.dart`).
- `reports/` — `presentation/` (`reports_tab.dart`, `weekly_report_screen.dart`), `data/weekly_report_loader.dart`, `domain/weekly_report.dart`.
- `ai/` — `ai_screen.dart` (+ controller/repo/DTOs under core/features/ai).
- `dev_gallery/` — `gallery_screen.dart` (debug-only).
- `dev_server_check/` — `server_check_screen.dart` (debug-only).

### `mobile/lib/l10n/` — Localization
- `app_fa.arb` — Farsi source strings (with placeholders, descriptions).
- `l10n.dart` — delegate setup.
- `gen/` — generated `app_localizations.dart`, `app_localizations_fa.dart`, `app_localizations.dart.fixed`.

### Assets
- `mobile/assets/branding/` — `logo-1024.png`, `logo-foreground.png`, `logo-white.png` (declared in pubspec `assets`).
- `mobile/assets/fonts/` — `Vazirmatn-Regular.ttf` (400), `Vazirmatn-Medium.ttf` (500), `Vazirmatn-Bold.ttf` (700).

### Tests (read-only reference)
- `mobile/test/` — unit/widget tests for controllers, screens, design system, API client, router redirects, etc. (`app_test.dart`, `auth_screens_test.dart`, `design_system_test.dart`, `gallery_test.dart`, `light_mode_tokens_test.dart`, `router_redirect_test.dart`, etc.)


## 4. Screen-by-Screen UI Analysis

### 4.1 WelcomeScreen — `/auth/welcome`
- **Purpose:** Signed-out landing: sign up, log in, or social sign-in.
- **Layout:** `AppScaffold(showAppBar: false)` → `SingleChildScrollView` → centered `Column` (logo image 120×120, app name h2, welcome title h3, body small, two `AppButton`s, `SocialSignInRow`).
- **Components:** `AppScaffold`, `AppButton` (primary + secondary), `SocialSignInRow` (shared auth form widget), `Image.asset`.
- **Styling:** Dark theme tokens, `AppSpacing.section` gaps, center-aligned.
- **Responsive:** Single column, horizontal page padding via `AppScaffold`.
- **Data:** `AppConfig.appName`, `l10n.authWelcome*`.
- **Interactions:** Buttons navigate via `context.go` to `/auth/signup`, `/auth/login`; social row triggers `SocialSignInController`.
- **API:** Social sign-in via `POST /auth/social` (currently not configured → shows calm notice).

### 4.2 LoginScreen — `/auth/login`
- **Purpose:** Email-or-phone + password sign-in (`POST /auth/login`).
- **Layout:** `AppScaffold` with appBar title + back `IconButton` → `SingleChildScrollView` → `Column` (subtitle, `IdentifierModeSwitch`, `AppTextField` identifier, `PasswordField`, `FriendlyError` on failure, `AppButton` primary loading, sign-up link row, `SocialSignInRow`).
- **Components:** `AppScaffold`, `AppTextField`, `PasswordField` (shared), `IdentifierModeSwitch` (shared), `AppButton`, `FriendlyError`.
- **Styling:** Inline local validation errors (`errorText`), Farsi, never blocks typing.
- **Data:** `LoginState` (pending, failure) from `loginProvider`.
- **Interactions:** Field mode switch (email/phone) changes keyboard type and label; submit validates locally then calls `loginProvider.notifier.submit`.
- **API:** `POST /auth/login` via `AuthRepository` → `ApiClient`; on success stores session, router redirects to `/home`.

### 4.3 SignUpScreen — `/auth/signup`
- **Purpose:** Account creation, email XOR phone + password (`POST /auth/signup`).
- **Layout:** Same shape as LoginScreen; on success navigates to `/auth/verify`.
- **Components:** Same shared auth widgets; `ref.listen` on `signUpProvider` to navigate on `succeeded`.
- **API:** `POST /auth/signup`; hands verification challenge to OTP controller.

### 4.4 OtpScreen — `/auth/verify`
- **Purpose:** Six-digit OTP entry with 60s resend cooldown.
- **Layout:** `AppScaffold` → `Column` (target text, validity hint, `AppTextField` code, `FriendlyError`, verify `AppButton` loading, resend `AppButton` secondary disabled during cooldown showing Persian cooldown seconds, edit-info text button, `EmptyState` fallback when not ready).
- **Components:** `AppScaffold`, `AppTextField`, `AppButton`, `FriendlyError`, `EmptyState`, `PersianNumbers.digits` for cooldown display.
- **Styling:** Cooldown disables resend button; inline errors.
- **Data:** `OtpState` (ready, target, isEmail, pending, cooldownSeconds, canResend, failure).
- **Interactions:** Submit verifies code; resend cooldown counted down locally (mirrors backend 60s rule).
- **API:** `POST /auth/verify`, resend endpoint; on success session gate opens → router to `/home`.



### 4.5 HomeScreen — `/home` (tab 0)
- **Purpose:** Dashboard: offline pill, error state, 7-day summary, latest values gauges, add record / view all buttons.
- **Layout:** `AppScaffold` → `SingleChildScrollView` → `Column` (`StatusPill` offline, `FriendlyError` error, summary caption, `LatestValuesCard`, two `AppButton`s).
- **Components:** `StatusPill`, `FriendlyError`, `LatestValuesCard` (feature-specific), `AppButton`, `HealthGauge` (inside LatestValuesCard).
- **Styling:** `StatusTone.gentleError` for offline; gauges use `MetricRanges.evaluate` for status.
- **Data:** `DashboardState` (offline, errorCode, summary, latestValues).
- **Interactions:** Gauge tap → loads `insightTrendController` then `context.go(/insights)`; "Add New" → `context.push(/home/records/new)`; "View All" → `context.push(/home/records)`.
- **API:** Dashboard reads local records (offline-first); sync status via `SyncStatusCard`.

### 4.6 LatestValuesCard (home component)
- **Purpose:** 3-per-row wrap of `HealthGauge` tiles for latest metric values.
- **Components:** `HealthGauge`, `AppButton` (view trend in bottom sheet).
- **Styling:** `AppRadii.card`-derived geometry (84px diameter, 6px stroke ring), status colors from tokens.
- **Responsive:** `LayoutBuilder` computes tile width from constraints (3 per row with gap).

### 4.7 SyncStatusCard (home/profile component)
- **Purpose:** Sync status: running pill + progress bar, completed line, pending/rejected counts, "Sync now" button.
- **Components:** `AppCard`, `StatusPill`, `AppProgressBar`, `AppButton`, `StatusPill`.
- **Data:** `SyncState` from `syncControllerProvider`.
- **API:** `syncControllerProvider.notifier.run(trigger: SyncRunTrigger.manual)`.

### 4.8 RecordsListScreen — `/home/records` (tab branch)
- **Purpose:** Paged, fully offline list of owner's local health records, grouped by day.
- **Layout:** `AppScaffold` → infinite-scroll `ListView` → day sections → `AppCard` rows (metric label, value, status `StatusPill` synced/pending/rejected + reject reason).
- **Components:** `AppCard`, `StatusPill` (synced/pending/rejected tones), `EmptyState` (when empty).
- **Styling:** `AppRadii.card`, Persian digits, Jalali dates.
- **Data:** `HealthRecordLocal` list via `recordsListControllerProvider`; infinite scroll near bottom edge.
- **API:** Fully offline (local sqflite); no backend calls on this screen.

### 4.9 ManualEntryScreen — `/home/records/new`
- **Purpose:** Create a new local health record (metric type, value, systolic/diastolic, unit, date/time, note).
- **Components:** `AppTextField`, chips for unit/gender-style selection, `AppButton` save.
- **API:** Writes to local DB via `HealthRecordRepository`; syncs later via sync worker.


### 4.10 InsightsScreen — `/insights` (tab 1)
- **Purpose:** Trend chart for one metric over 7/30/90-day range, with stats and baseline.
- **Layout:** `AppScaffold` → `ListView` → metric/range picker row, `AppCard` chart container, trend status pill, stats rows (`_Row`), baseline section, `_NoData` fallback, `FriendlyError`.
- **Components:** `AppCard`, `StatusPill`, `InsightsTrendChart` (fl_chart), `FriendlyError`.
- **Styling:** `AppRadii.card`; honest "insufficient data" states; never medical diagnosis.
- **Data:** `InsightTrendState` (metricType, range, trend stats, coverage, baseline).
- **Interactions:** Picker changes metric/range → `ctrl.load(...)`.
- **API:** Analytics endpoint via `insightTrendController` (reads server daily averages).

### 4.11 AiScreen — `/ai` (tab 2)
- **Purpose:** AI chat: status gate, then `GET /ai/status` + `POST /ai/messages` contract chat.
- **Layout:** `AppScaffold(padded: false)` → switch on `AiGate` (`_Loading` / `EmptyState` unavailable / `_Chat`) → `_Disclaimer`.
- **Components:** `EmptyState`, `FriendlyError`, custom chat bubbles (user = Sky soft tint, assistant = Berry soft tint), custom send button (56px min tap target), `TextField` (not `AppTextField`).
- **Styling:** Berry/Sky soft tints; disclaimer caption "not a doctor".
- **Data:** `AiChatState` (gate, messages, error, sending).
- **Interactions:** Send message, retry status, clear error.
- **API:** `GET /ai/status`, `POST /ai/messages` via `aiChatController` (core/features/ai).

### 4.12 ProfileScreen — `/profile` (tab 3)
- **Purpose:** Read `GET /profile`, show contract fields with Persian digits + Jalali timestamp; actions: edit, change password, connected devices, sign out, theme toggle.
- **Layout:** `AppScaffold` → profile cards/rows, `AppCard`, `StatusPill` (connected devices), `AlertDialog` sign-out confirmation.
- **Components:** `AppCard`, `AppButton`, `StatusPill`, `ConnectedDevicesScreen` (push), `ChangePasswordScreen` (push), `ProfileEditScreen` (push via `MaterialPageRoute`), `ThemeToggleButton`.
- **Styling:** Label/value rows with `VerticalDivider`, tokens only.
- **Data:** `ProfileDto` from `profileControllerProvider`.
- **Interactions:** Edit pushes `ProfileEditScreen`; sign-out shows `AlertDialog` then clears tokens + wipes local DB.
- **API:** `GET /profile` via `ProfileRepository`; PATCH via edit screen.

### 4.13 ProfileEditScreen — pushed from Profile
- **Purpose:** Edit name, age, gender, height+unit, weight+unit; client validation; `PATCH /profile`.
- **Layout:** `AppScaffold` → `Column` sections (text fields, unit chips, gender chips) → cancel + save `AppButton`s.
- **Components:** `AppTextField`, `AppButton`, `AppCard`, custom `_chip` widgets (duplicate of onboarding chip pattern).
- **API:** `PATCH /profile` via `ProfileController.save` → `ProfileRepository`.

### 4.14 ChangePasswordScreen — pushed from Profile
- **Purpose:** Change password.
- **Components:** `AppTextField` (obscure), `AppButton`.
- **API:** Password change endpoint.

### 4.15 ConnectedDevicesScreen — pushed from Profile
- **Purpose:** Connected health devices / OS health store bridge (read-only).
- **API:** Device registry / health platform (read-only per `health` package comment).


### 4.16 OnboardingScreen — `/onboarding` (F04)
- **Purpose:** One-time post-first-login profile completion: name, age, gender, height+unit, weight+unit; one question per step, skippable, progress bar, single partial PATCH at end.
- **Layout:** `AppScaffold` → step content (text field or chips) → `AppProgressBar` → continue/submit buttons.
- **Components:** `AppTextField`, `AppProgressBar`, `AppButton`, `AppCard`, custom `_chip`.
- **Styling:** Progress bar reflects answers collected; chips show check icon + color.
- **Data:** `OnboardingController`/`onboardingProvider` (step, answers).
- **API:** Single partial `PATCH /profile` on `finish()`.

### 4.17 WeeklyReportScreen — `/reports` (tab position 4)
- **Purpose:** Weekly report loaded once, retry on error; metric cards + limitations + disclaimer.
- **Layout:** `Scaffold` (NOT `AppScaffold` — deviation) → `AppBar` → `ListView` with `report.when` (loading `CircularProgressIndicator`, error `_ErrorView`, data `_ReportView`).
- **Components:** `_ReportView`, `_MetricCard` (Material `Card`, NOT `AppCard`), `_ReasonCard` (Material `Card`), `_ErrorView` (uses `FilledButton`, NOT `AppButton`), `Text` with explicit `textDirection: TextDirection.rtl`.
- **Styling:** **Deviates from design system** — uses raw `Card`, `SizedBox(16/24)`, `FilledButton`, hardcoded padding 16/24, explicit `textDirection` rather than app-wide RTL wrapper. Inconsistent with rest of app.
- **Data:** `WeeklyReportResult` from `weeklyReportProvider` (`FutureProvider` calling `loadWeeklyReport`).
- **API:** Weekly report endpoint via `weekly_report_loader.dart`.
- **Note:** This screen is the strongest candidate for restyle/refactor to align with the design system.

### 4.18 GalleryScreen — `/dev/gallery` (debug only)
- **Purpose:** Visual QA: every design-system component in every state (colors, typography, buttons, cards, inputs, feedback, empty state, formatters).
- **Components:** All design_system components.
- **Note:** Valuable reference for the redesign; should be preserved/extended.

### 4.19 ServerCheckScreen — `/dev/server-check` (debug only)
- **Purpose:** Backend health probe UI (`/health`, `/ready`).

### Screens with similar structure
- **LoginScreen & SignUpScreen:** Nearly identical layout (identifier field + password + error + button + social row). Share `auth_form_widgets.dart` (`IdentifierModeSwitch`, `PasswordField`, `SocialSignInRow`).
- **ProfileEditScreen & OnboardingScreen:** Both ask name/age/gender/height+unit/weight+unit with chips and `AppTextField`; both define a local `_chip` widget (duplicated pattern).
- **HomeScreen & ProfileScreen:** Both use `AppScaffold` + `Column`/`ListView` + `StatusPill`/`FriendlyError`/`AppCard`.


## 5. Existing Design System Analysis

### Centralized design tokens (`mobile/lib/design_system/tokens.dart`)
All values are centralized in `AppThemeTokens` (a `ThemeExtension`) with light + dark palettes.

#### Dark palette (default)
| Token | Value |
|---|---|
| background | `0xFF0B1220` (near-black navy) |
| surface | `0xFF111A2E` |
| surfaceElevated | `0xFF1A2540` |
| surfaceSunken | `0xFF0F172A` |
| outline | `0xFF243049` |
| outlineStrong | `0xFF475569` |
| text | `0xFFF1F5F9` (off-white) |
| textMuted | `0xFFCBD5E1` |
| textSubtle | `0xFF94A3B8` |
| disabled | `0xFF475569` |
| primary (Sky) | `0xFF60A5FA` |
| primaryPressed | `0xFF3B82F6` |
| primarySoft | `0xFF1E3A5F` |
| success (Leaf) | `0xFF22C55E` |
| successSoft | `0xFF123524` |
| warning (Amber) | `0xFFF59E0B` |
| warningSoft | `0xFF3A2A10` |
| danger | `0xFFEF4444` |
| dangerSoft | `0xFF3B1D22` |
| error (Coral) | `0xFFF87171` |
| errorSoft | `0xFF3B1D22` |
| berry (AI) | `0xFFA855F7` |
| berrySoft | `0xFF2E1A47` |
| scrim | `0xCC05080F` |

#### Light palette
| Token | Value |
|---|---|
| background | `0xFFFFFFFF` |
| surface | `0xFFF8FAFC` |
| surfaceElevated | `0xFFFFFFFF` |
| surfaceSunken | `0xFFF1F5F9` |
| outline | `0xFFE2E8F0` |
| outlineStrong | `0xFF94A3B8` |
| text | `0xFF0F172A` |
| textMuted | `0xFF475569` |
| textSubtle | `0xFF94A3B8` |
| disabled | `0xFFCBD5E1` |
| primary (Sky) | `0xFF3B82F6` |
| primaryPressed | `0xFF1D4ED8` |
| primarySoft | `0xFFDBEAFE` |
| success | `0xFF22C55E` |

## 6. Component Dependency Analysis

### Shared across multiple screens
| Component | File | Used by |
|---|---|---|
| `AppScaffold` | `design_system/components/app_scaffold.dart` | Nearly every screen (except WeeklyReportScreen) |
| `AppButton` | `design_system/components/app_button.dart` | All screens (primary action, secondary, text variants) |
| `AppTextField` | `design_system/components/app_text_field.dart` | Login, SignUp, Otp, ProfileEdit, Onboarding, ManualEntry |
| `AppCard` | `design_system/components/app_card.dart` | Profile, RecordsList, Insights, SyncStatusCard, LatestValues (indirectly) |
| `StatusPill` | `design_system/components/status_pill.dart` | Home, RecordsList, Profile, Insights, SyncStatusCard |
| `FriendlyError` | `design_system/components/friendly_error.dart` | Login, SignUp, Otp, Home, Profile, Insights, Records |
| `EmptyState` | `design_system/components/empty_state.dart` | Otp (fallback), RecordsList (empty), Profile |
| `AppProgressBar` | `design_system/components/app_progress_bar.dart` | Onboarding, SyncStatusCard |
| `HealthGauge` | `design_system/components/health_gauge.dart` | Home (via LatestValuesCard) |
| `IdentifierModeSwitch`, `PasswordField`, `SocialSignInRow` | `features/auth/auth_form_widgets.dart` | Login, SignUp, Otp |
| `context.tokens` / `AppTypeScale` | `design_system/tokens.dart` | All UI |

### Tightly coupled to specific pages
- `LatestValuesCard` — Home only.
- `SyncStatusCard` — Home & Profile (imported into both).
- `InsightsTrendChart` — Insights only.
- `OnboardingScreen` — `/onboarding` route only.
- `WeeklyReportScreen` — `/reports` only (and deviates from design system).
- `_chip` local widget — duplicated in ProfileEditScreen & OnboardingScreen (not shared).

### Components containing business logic
- `SyncStatusCard` — reads `syncControllerProvider`, calls `syncControllerProvider.notifier.run(...)` (UI + API).
- `HomeScreen` — reads `dashboardControllerProvider`, triggers `insightTrendController.load` + navigation.
- `InsightsScreen` — reads `insightTrendControllerProvider`, calls `load(...)`.
- `ProfileScreen` — triggers `profileController.load()`, sign-out flow (wipes local DB).
- `OnboardingScreen` — drives `onboardingController.answerCurrent/next/finish` + PATCH.
- Auth screens — call controller `.submit`/`.verify` which call repositories → API.
- `RecordsListScreen` — infinite scroll → `recordsListControllerProvider.notifier.loadMore()`.

### Primarily presentational components (good restyle candidates)
- `AppButton`, `AppCard`, `AppTextField`, `AppScaffold`, `AppProgressBar`, `EmptyState`, `FriendlyError`, `StatusPill`, `HealthGauge` — pure UI, read `context.tokens`, no API calls. Safe to restyle.

### Combined UI + state + API (refactor carefully)
- `SyncStatusCard`, `HomeScreen`, `InsightsScreen`, `ProfileScreen`, `OnboardingScreen`, all auth screens — these couple Riverpod provider reads/writes with UI; a redesign must preserve the provider contracts.

### Components that could be restyled without affecting functionality
`AppButton`, `AppCard`, `AppTextField`, `AppScaffold`, `AppProgressBar`, `EmptyState`, `FriendlyError`, `StatusPill`, `HealthGauge`, `ThemeToggleButton`. These are pure presentation over `context.tokens`.

### Components requiring careful refactoring before redesign
- `WeeklyReportScreen` — bypasses design system (`Card`, `FilledButton`, hardcoded spacing, explicit `textDirection`); must be refactored to use `AppScaffold`/`AppCard`/`AppButton` without changing its `weeklyReportProvider` data contract.
- Duplicated `_chip` in ProfileEditScreen & OnboardingScreen — extract to shared chip component before restyling to avoid inconsistency.
- `AiScreen` chat input uses raw `TextField` not `AppTextField` — unify for consistency.
- `GalleryScreen` is dev-only; preserve as visual reference.


## 7. Frontend and Backend Boundaries

### API client implementation
- `mobile/lib/core/network/api_client.dart` — `ApiClient` wraps `dio`, attaches `Authorization: Bearer <access>` header (skipped for `/health`, `/ready`, and `f02_no_auth` calls), handles 401 with one `POST /auth/refresh` (shared lock for parallel 401s), refresh token rotated and saved before replay, on refresh failure clears session + emits `SignOutBus`.
- Timeout: 15s connect/send/receive.
- `ApiResult<T>` sealed: `ApiOk<T>` (data + optional `requestId`) / `ApiErr<T>` (AppFailure).
- `AppFailure` (`core/errors/app_failure.dart`) — sealed with 9 subtypes (network, timeout, offline, validationError, unauthorized, forbidden, notFound, conflict, rateLimited, internalError, unknown); maps backend `error.code` → Farsi message via `l10n`; raw English `message` never shown.

### API service files
- `core/network/api_client.dart` — the single HTTP client (`getHealth`, `getReady`, `_getMap`, `_post`, `_patch`, `_put`, `_delete`, `_signOut`).
- `features/auth/auth_repository.dart` — `POST /auth/signup`, `/auth/verify`, `/auth/login`, `/auth/social`, `logout`.
- `features/profile/profile_repository.dart` — `GET /profile`, `PATCH /profile`.
- `core/features/ai/ai_repository.dart` — `GET /ai/status`, `POST /ai/messages`.
- `core/features/sync/` — sync worker endpoints (`/sync/*`, `/devices/*`, `/devices/sources`).
- `features/reports/data/weekly_report_loader.dart` — weekly report loader.

### Data fetching mechanisms
- Riverpod providers (`NotifierProvider`, `FutureProvider`) in screens/controllers; controllers call repositories → `ApiClient`.
- `weeklyReportProvider` is a `FutureProvider` directly in the screen file (deviation from controller layering).

### Authentication integration
- Tokens (access + refresh) in `flutter_secure_storage` (`SecureTokenStore`).
- `SessionController` (Notifier<SessionStatus>: restoring/signedOut/signedIn) restores at startup, `signIn` saves pair, `signOut` clears + wipes local DB.
- Router redirect gate: signed-out users only see auth routes; signed-in users go to shell.
- `SignOutBus` emits on forced sign-out (refresh failure); `SessionController` listens and sets `signedOut`.

### Request/response handling
- Request: bearer attached by `_AuthInterceptor`; base URL from `--dart-define=API_BASE_URL` (default `http://127.0.0.1:8000/api/v1`).
- Response: parsed into hand-written DTOs (`fromJson` reads known keys, ignores rest — additive-safe).
- Errors: `DioException` → `AppFailure` → Farsi `message(l10n)`.

### Error handling
- All errors converted to `AppFailure`; UI shows `FriendlyError` with `failure.message(l10n)` and optional retry.
- Validation errors are local (inline `errorText`) and never block typing.
- Network/timeout/offline distinguished by code.

### Loading states
- `isLoading` on `AppButton` (spinner, ignores taps).
- `CircularProgressIndicator` in `_Loading` (AI) and WeeklyReport loading.
- `AppProgressBar` for sync progress.

### Data transformation
- `ProfileDto`, `SessionResponseDto`, `TokenPairDto`, `DeviceRead`, `SyncChange`, `HealthRecordLocal`, `WeeklyReport` domain models.
- `isProfileComplete(ProfileDto)` extension in `profile_dtos.dart`.
- Persian digits (`PersianNumbers`) and Jalali dates (`JalaliDates`) applied at display layer only; storage/API stay Latin/UTC.

### Frontend models and types
- DTOs in `core/network/` (auth_dtos, dtos, profile_dtos, sync_dtos).
- Domain models in features (e.g., `features/reports/domain/weekly_report.dart`, `features/records/data/health_record_local.dart`).

## 8. UI Redesign Opportunities

### A. Keep (function + structure sound)
- `design_system/` tokens, theme, and all presentational components (`AppButton`, `AppCard`, `AppTextField`, `AppScaffold`, `AppProgressBar`, `EmptyState`, `FriendlyError`, `StatusPill`, `HealthGauge`).
- `app/router.dart` routing structure and `AppRoutes` constants.
- `app/app_shell.dart` `StatefulShellRoute` tab shell.
- `core/theme/theme_controller.dart` + `theme_store.dart` dark/light persistence.
- `l10n/` localization infrastructure and Farsi strings.
- `core/network/` API client, DTOs, `AppFailure`, repositories (backend contract).
- `app/app.dart` root widget & `main.dart` bootstrap.

### B. Restyle (function good, visual appearance should change)
- `AppButton` — could add new visual styles (outline, ghost, icon-only) while keeping 3 existing variants.
- `AppCard` — could introduce new card variants (filled, outlined, borderless).
- `StatusPill` — new tone variants.
- `HealthGauge` — new gauge visuals (same geometry contract).
- `EmptyState` / `FriendlyError` — new illustration/tone treatment.
- Screens: `WelcomeScreen`, `LoginScreen`, `SignUpScreen`, `OtpScreen`, `HomeScreen`, `InsightsScreen`, `ProfileScreen`, `ProfileEditScreen`, `OnboardingScreen`, `RecordsListScreen`, `ManualEntryScreen` — restyle layout/spacing/colors, keep provider contracts.

### C. Refactor (structural improvements to support new design system)
- `WeeklyReportScreen` — replace raw `Card`/`FilledButton`/hardcoded spacing/explicit `textDirection` with `AppScaffold`/`AppCard`/`AppButton`; keep `weeklyReportProvider` data contract.
- Extract shared `_chip` into `design_system/components/app_chip.dart` (duplicated in ProfileEditScreen & OnboardingScreen).
- Unify `AiScreen` chat input to use `AppTextField`.
- Extract shared `MetricLabel` resolver (duplicated across 5 screens).
- Extract shared `LabelValueRow` (ProfileScreen `_row`, InsightsScreen `_Row`).

### D. Replace (entirely)
- None strictly required. No third-party UI library (beyond Material) is entrenched enough to mandate replacement. `fl_chart` (charts) could be replaced if the new UX demands a different charting look, but that's optional.

### E. Introduce (missing design-system foundations)
- `design_system/components/app_chip.dart` — shared selection chip.
- `design_system/components/app_avatar.dart` — user avatar (none exists).
- `design_system/components/app_divider.dart` — themed divider.
- `design_system/components/app_list_tile.dart` — themed list tile.
- `design_system/components/app_dialog.dart` — themed AlertDialog (Profile sign-out uses raw `AlertDialog`).
- `design_system/components/app_bottom_sheet.dart` — themed bottom sheet (LatestValuesCard uses raw `Navigator`/bottom sheet pattern).
- Design-token documentation / Storybook-style gallery expansion (GalleryScreen already exists; extend it).
- A shared `ScreenHeader` component (app bar + back button pattern repeated in Login/SignUp/Otp/Profile/Insights).


## 9. Technical Risks and Potential Problems

| Risk | Description | Mitigation |
|---|---|---|
| Shared component dependencies | `AppButton`/`AppCard`/`AppTextField`/`AppScaffold` are used on nearly every screen; a breaking change to their signatures ripples widely. | Make changes additive (optional params, new variants); keep existing constructor signatures. |
| Routing dependencies | Route path strings in `AppRoutes` are referenced across screens and the router gate. | Do not change route paths; only change visuals of screens at those paths. |
| State management dependencies | Screens read specific Riverpod providers (`dashboardControllerProvider`, `syncControllerProvider`, etc.). | Preserve provider names/types and state shapes; restyle only the `build` output. |
| API integration risks | `AppFailure` codes map to backend `error.code`; DTO `fromJson` shapes are frozen. | Do not alter DTO fields or failure codes; UI must still display the same Farsi messages per code. |
| Authentication risks | Session gate, token storage, sign-out wipe logic are security-sensitive. | Do not touch `session_controller.dart`, `token_store.dart`, `api_client.dart` auth flows. |
| CSS conflicts | Not applicable (Flutter, no CSS). Theme extensions (`context.tokens`) must remain compatible with light/dark toggle. | Keep `AppThemeTokens` shape; add new tokens optionally. |
| Responsive design issues | App is mobile-only; `LatestValuesCard` uses `LayoutBuilder` for 3-per-row. | Preserve responsive wrap logic; test on multiple screen widths. |
| Third-party UI library dependencies | Only Material + `fl_chart` + `flutter_markdown_plus`. Low risk. | Keep library usage; restyle via theme. |
| Components that may break if structure changes | `WeeklyReportScreen` (bypasses design system), `AiScreen` (raw `TextField`), duplicated `_chip`. | Refactor these first, then restyle. |
| RTL (Farsi) | App is always RTL; `Directionality` wrapper + `textDirection` in some places. | Ensure new designs respect RTL; test with Farsi text (longer words, digit shapes). |
| Persian digits & Jalali dates | Display layer transforms Latin→Persian and UTC→Jalali. | Preserve `PersianNumbers`/`JalaliDates` usage; do not change underlying data. |

### Regression avoidance
1. Restyle-only phase: change visuals of presentational components without altering signatures.
2. Provider contracts unchanged: screens keep reading/writing the same Riverpod providers.
3. Backend contract unchanged: DTOs, failure codes, endpoints untouched.
4. Route paths unchanged.
5. Keep the dev `GalleryScreen` as a visual regression reference; extend it with new component variants.
6. Run existing widget/unit tests (`mobile/test/`) after each phase.

- `MetricStatus`/`MetricBand` in `features/home/metric_bands.dart`.

### Files/functions that must remain functionally unchanged during redesign
| File | Why |
|---|---|
| `core/network/api_client.dart` | HTTP contract, 401 refresh, error mapping — backend-coupled |
| `core/network/api_config.dart` | Base URL, header names |
| `core/network/token_store.dart` + `SecureTokenStore` | Token persistence contract |
| `core/network/providers.dart` | Provider wiring |
| `core/errors/app_failure.dart` | Failure codes mapped to backend `error.code` |
| `core/network/auth_dtos.dart`, `dtos.dart`, `profile_dtos.dart`, `sync_dtos.dart` | `fromJson` shapes must match frozen backend contract |
| `features/auth/auth_repository.dart` | Auth endpoint shapes |
| `features/auth/session_controller.dart` | Session lifecycle + router gate |
| `features/auth/auth_controller.dart` | Login/signup/OTP/social provider contracts |
| `features/profile/profile_repository.dart` | Profile GET/PATCH contract |

## 10. Recommended Redesign Architecture

### Design tokens
- Keep `AppThemeTokens` (ThemeExtension) as single source of truth; extend with new semantic tokens if needed (e.g., `surfaceBrand`, `inkOnBrand`).
- Keep light/dark palettes; allow the new UX to redefine hues while preserving token names so all components recolor.

### Global theme
- `buildAppTheme(isDarkMode)` in `design_system/theme.dart` remains the entry point; `ThemeData.extensions` injects `AppThemeTokens`.
- Add new `ThemeData` overrides for any new component (e.g., `ChipTheme`, `DialogTheme`) in `buildFromTokens`.

### Typography system
- `AppTypeScale` stays; Vazirmatn remains the single family (Farsi support required).
- Add semantic text styles (e.g., `label`, `captionStrong`) if the new UX needs them, all backed by Vazirmatn.

### Reusable buttons
- `AppButton` keeps `primary`/`secondary`/`text`; add optional variants (outline, icon-only) via `AppButtonVariant` extension without removing existing ones.
- Preserve `isLoading`, `minHeight 64`, `radius 16`, tap target 56px.

### Reusable cards
- `AppCard` keeps radius 20 + 1px outline; add variants (filled/elevated/borderless) via optional parameters.

### Form components
- `AppTextField` stays; add `AppCheckbox`, `AppRadio`, `AppSwitch` if needed by new UX, following the same token/radius conventions.

### Navigation components
- `AppShell` bottom nav stays (72px, 5 destinations). Add optional top `AppScreenHeader` (title + back) to standardize screens that currently build ad-hoc app bars.

### Layout components
- `AppScaffold` stays; add `AppPage`/`AppSection` wrappers for consistent padding/scroll behavior.

## 11. Implementation Roadmap

### Phase 1 — Foundations (safe, no screen changes)
**Objective:** Lock in design tokens and add missing shared primitives; verify no regressions.
**Files involved:** `design_system/tokens.dart`, `design_system/theme.dart`, new `design_system/components/app_chip.dart` (+ maybe `app_divider.dart`, `app_dialog.dart`).
**Dependencies:** Existing `design_system/` only.
**Risks:** Token rename could break all readers — avoid renames; only add.
**Expected result:** A superset of tokens/components; existing app unchanged visually.
**Testing:** Run `flutter analyze` + existing widget/unit tests (`mobile/test/design_system_test.dart`, `light_mode_tokens_test.dart`, `gallery_test.dart`).

### Phase 2 — Restyle presentational components
**Objective:** New visual look for `AppButton`, `AppCard`, `AppTextField`, `AppScaffold`, `AppProgressBar`, `EmptyState`, `FriendlyError`, `StatusPill`, `HealthGauge`.
**Files involved:** `design_system/components/*.dart`.
**Dependencies:** Phase 1 tokens.
**Risks:** Component signature changes ripple to all screens — keep constructors backward-compatible.
**Expected result:** All shared components wear new design; screens using them inherit new look automatically.
**Testing:** `GalleryScreen` visual QA; existing tests.

### Phase 3 — Refactor inconsistent screens/components
**Objective:** Bring outliers in line with design system.
**Files involved:** `features/reports/presentation/weekly_report_screen.dart` (→ `AppScaffold`/`AppCard`/`AppButton`), extract shared `app_chip.dart` (used by ProfileEditScreen & OnboardingScreen), unify `AiScreen` chat input to `AppTextField`, extract shared `MetricLabel` + `LabelValueRow`.
**Dependencies:** Phase 2 components.
**Risks:** `WeeklyReportScreen` logic must be preserved exactly (data contract via `weeklyReportProvider`).
**Expected result:** Consistent component usage; no duplicated `_chip`; no raw `Card`/`FilledButton` outside design system.
**Testing:** `weekly_report_test.dart`, `reports_tab_test.dart`, `ai_screens_test.dart`, `profile_screens_test.dart`.

### Phase 4 — Screen-by-screen visual redesign (10 UX screens)
**Objective:** Apply new UX to each screen while preserving providers, routes, and API contracts.
**Screens:** Welcome, Login, SignUp, Otp, Home, Insights, AI, Profile, ProfileEdit, Onboarding, RecordsList, ManualEntry, WeeklyReport (refactored in Phase 3).
**Files involved:** `features/*/*_screen.dart`.
**Dependencies:** Phases 1–3.
**Risks:** Accidental changes to provider reads/writes or navigation logic; RTL/Farsi text overflow.
**Expected result:** New visual design on all screens; identical behavior and data flow.
**Testing:** Widget tests per screen (`auth_screens_test.dart`, `profile_screens_test.dart`, `records_screens_test.dart`, etc.); manual RTL/Farsi review.

### Phase 5 — Polish & regression sweep
**Objective:** Final visual QA via `GalleryScreen`, edge cases (empty states, errors, loading, dark/light toggle, RTL).
**Files involved:** `design_system/gallery/gallery_sections.dart`, all screens.
**Dependencies:** All prior phases.

## 12. Required Deliverable Confirmation

This file `FRONTEND_UI_AUDIT.md` is the only file created. It contains all 11 required sections.

---

## Final Verification

### 1. No source files were modified
Confirmed. Only read operations were performed (file reads, directory listings, `git status`).

### 2. No dependencies were installed or removed
Confirmed. No `flutter pub` or package manager commands were run.

### 3. No backend files were changed
Confirmed. Backend under `Test-P1/backend/` was not touched.

### 4. Files inspected
**Mobile frontend (primary subject):**
- `mobile/pubspec.yaml`, `mobile/l10n.yaml`, `mobile/analysis_options.yaml`
- `mobile/lib/main.dart`
- `mobile/lib/app/app.dart`, `app_shell.dart`, `constants.dart`, `router.dart`
- `mobile/lib/design_system/tokens.dart`, `theme.dart`
- `mobile/lib/design_system/components/app_button.dart`, `app_card.dart`, `app_scaffold.dart`, `app_text_field.dart`, `app_progress_bar.dart`, `empty_state.dart`, `friendly_error.dart`, `health_gauge.dart`, `status_pill.dart`
- `mobile/lib/design_system/gallery/gallery_sections.dart`
- `mobile/lib/core/theme/theme_controller.dart`, `theme_store.dart`
- `mobile/lib/core/network/api_client.dart`, `api_config.dart`, `providers.dart`, `token_store.dart`, `auth_dtos.dart`, `dtos.dart`, `profile_dtos.dart`, `sync_dtos.dart`, `app_failure.dart`
- `mobile/lib/core/utils/jalali_dates.dart`, `persian_numbers.dart`
- `mobile/lib/l10n/app_fa.arb`
- `mobile/lib/features/auth/welcome_screen.dart`, `login_screen.dart`, `sign_up_screen.dart`, `otp_screen.dart`, `auth_controller.dart`, `auth_form_widgets.dart`, `session_controller.dart`
- `mobile/lib/features/home/home_screen.dart`, `latest_values_card.dart`, `sync_status_card.dart`
- `mobile/lib/features/insights/insights_screen.dart`
- `mobile/lib/features/ai/ai_screen.dart`
- `mobile/lib/features/profile/profile_screen.dart`, `profile_edit_screen.dart`
- `mobile/lib/features/onboarding/onboarding_screen.dart`
- `mobile/lib/features/records/records_list_screen.dart`
- `mobile/lib/features/reports/presentation/weekly_report_screen.dart`
- `mobile/lib/features/dev_gallery/gallery_screen.dart`
- `mobile/assets/branding/*`, `mobile/assets/fonts/*`

**Backend (read-only context, not modified):**
- `Test-P1/backend/` structure inspected at top level only.

### 5. Anything not inspected or verified
- Flutter SDK version actually installed (not pinned; only `sdk: ^3.13.5` constraint in pubspec).
- Whether `flutter analyze` passes (not run, to avoid any risk).
- Whether the app builds/runs (not built).
- Exact contents of some deeply nested core feature files under `core/features/ai/`, `core/features/sync/`, `core/features/analytics/`, `core/features/connected_devices/`, `core/features/devices/`, `core/features/health/` (listed but not all fully read; their role as cross-cutting business features is established from file names and imports).
- `mobile/test/` test file contents (listed, not read).
- `Test-P1/backend/` API route definitions (not read; frontend contracts inferred from DTOs and `docs/api/` references in comments).
- `docs/` directory contents (referenced in code comments but not read).

### 6. `FRONTEND_UI_AUDIT.md` is the only file created
Confirmed. This report is the sole new file; it is saved at `c:\Users\Salar_vljd\Desktop\1\Test-P1\FRONTEND_UI_AUDIT.md`. No other files were created, modified, deleted, renamed, or moved.

**Risks:** None new.
**Expected result:** Signed-off visual redesign; zero functional regressions.
**Testing:** Full test suite + `flutter analyze`; GalleryScreen on real device.

**Ordering principle:** Reusable components and foundations before individual screens (as required). Backend files, API contracts, DTOs, failure codes, route paths, and providers remain untouched throughout.


### Page-specific components
- Keep feature-specific components (`LatestValuesCard`, `InsightsTrendChart`, `HealthGauge`, `SyncStatusCard`) but restyle their internals to use design-system primitives.

### Responsive design strategy
- Mobile-first; `LayoutBuilder`-based wraps where needed; keep `pageHorizontal = 20`; min tap target 56px; test on small/large phones and tablets.

### Introduction without disruption
- Introduce new components **additively** alongside old ones.
- Restyle screens one at a time, verifying provider reads/writes and route behavior are unchanged.
- Keep `GalleryScreen` updated as the visual source of truth.

| `core/theme/theme_store.dart` + `theme_controller.dart` | Theme persistence (UI-visible but state must persist) |
| `app/router.dart` + `app/constants.dart` (AppRoutes) | Route path strings are the navigation contract |
| `l10n/app_fa.arb` + generated `app_localizations*.dart` | All UI strings; keys referenced by screens |
| `core/features/sync/` | Sync protocol with backend |

### Areas where UI components are coupled to backend logic
- `SyncStatusCard` reads `SyncState.errorCode` and renders `AppFailure.fromCode(...).message(l10n)`.
- `OtpScreen` cooldown mirrors backend 60s rule.
- `ProfileScreen` sign-out wipes local DB (backend-coupled session lifecycle).
- `HomeScreen` summary/record counts come from backend-synced local data.
- Redeskin must keep reading the same providers and displaying the same failure codes/messages.

### Opportunities for reusable components
- Extract shared `_chip` (selection chip with check icon) into `design_system/components/app_chip.dart`.
- Extract a shared `MetricLabel`/metric-name resolver (duplicated in HomeScreen, LatestValuesCard, RecordsListScreen, InsightsScreen, WeeklyReportScreen).
- Extract a shared `LabelValueRow` (used in ProfileScreen `_row` and InsightsScreen `_Row`).
- Unify chat input in AiScreen to `AppTextField`.

| successSoft | `0xFFDCFCE7` |
| warning | `0xFFF59E0B` |
| warningSoft | `0xFFFEF3C7` |
| danger | `0xFFDC2626` |
| dangerSoft | `0xFFFEE2E2` |
| error | `0xFFF87171` |
| errorSoft | `0xFFFEE2E2` |
| berry | `0xFFA855F7` |
| berrySoft | `0xFFF3E8FF` |
| scrim | `0xCC05080F` |

### Typography (`AppTypeScale`)
- h1: 40px, w700, height 48/40
- h2: 32px, w700, height 40/32
- h3: 24px, w500, height 32/24
- h4: 19px, w600, height 28/19
- body: 18px, w400, height 28/18, letterSpacing 0.18
- bodyMedium: 18px, w500
- small: 16px, w400, height 24/16
- smallMedium: 16px, w500
- caption: 14px, w400, height 20/14 (floor)
- Font family: `Vazirmatn` (all styles).

### Spacing (`AppSpacing`, base unit 4)
- xs=4, sm=8, md=12, lg=16, xl=24, xxl=32, section=48, huge=64, pageHorizontal=20.

### Radii (`AppRadii`)
- chip=8, textField=12, button=16, card=20, modal=28, pill=999.

### Motion (`AppMotion`)
- standard=240ms, reduced=120ms (when OS reduce motion).

### Sizes (`AppSizes`)
- minTapTarget=56 (from rules.md), buttonMinHeight=64, progressBarHeight=8, borderWidth=1.

### Border treatment
- Cards: radius 20, 1px outline, **no drop shadow** (dark theme: elevation via lighter surface + hairline).
- Text fields: radius 12, focus ring 2px primary, error coral.
- Buttons: radius 16, min height 64.

### Centralization assessment
- **Centralized:** Colors, radii, spacing, motion, type scale, button/input/scaffold/card/pill/error/empty-state components are all in `design_system/` and read via `context.tokens`.
- **Duplicated / inconsistent:** `WeeklyReportScreen` (`mobile/lib/features/reports/presentation/weekly_report_screen.dart`) uses raw `Material` `Card`, `FilledButton`, hardcoded `EdgeInsets.all(16/24)`, `SizedBox(16/24)`, explicit `textDirection: TextDirection.rtl` — bypassing `AppScaffold`, `AppCard`, `AppButton`, and the RTL wrapper. Also, `ProfileScreen`, `ProfileEditScreen`, and `OnboardingScreen` each define their own local `_chip` widget (duplicated chip pattern, not extracted to design system).

### Additional context inspected
- `docs/ui/UI_INVENTORY.md` — a pre-existing (untracked) UX reference generated from the source code, corroborating the routes, components, design tokens, accessibility/tap-target conventions, and RTL notes documented above. Not created or modified by this audit.


## 13. Mandatory Redesign Constraints (Flutter, Dart & Persian-Only UI)

The following constraints were specified as mandatory for the upcoming frontend redesign. They must be honored by any implementation and are additive to the recommendations in Sections 8–11.

### A. Framework & language (keep as-is)
1. **Keep Flutter and Dart.** Do not migrate to another frontend framework or programming language.
2. **Preserve Riverpod** (`flutter_riverpod: ^3.4.3`) and **GoRouter** (`^18.0.2`) and the existing application architecture (feature-based modules, shared `design_system/`, `core/network/`, `app/` shell/routing).
3. Do not change backend contracts, API data formats, database structures, or business logic.

### B. Persian (Farsi)-only UI
4. The application supports Persian (Farsi) **exclusively**.
5. Use **`fa_IR`** as the application locale (`AppConfig.locale = Locale('fa', 'IR')`).
6. **Preserve Vazirmatn** as the primary font family (Regular 400 / Medium 500 / Bold 700, assets in `mobile/assets/fonts/`).
7. All screens must follow **RTL layout conventions** (`TextDirection.rtl`, app-wide `Directionality` wrapper in `TestP1App.build`).
8. Preserve **Persian digit formatting** (`PersianNumbers.toPersian` / `PersianNumbers.format`) and **Jalali date formatting** (`JalaliDates` via `shamsi_date: ^1.1.1`).
9. Handle **mixed-direction content correctly**, including phone numbers, email addresses, OTP codes, URLs, and numerical values (Latin digits/URLs embedded in Persian RTL text).
10. Review **chart axes, labels, tooltips, navigation, forms, dialogs, and bottom sheets** for proper Persian RTL presentation (e.g., `fl_chart` in InsightsScreen, `Icons.chevron_left` directionality, `AlertDialog`, `AppButton`, `AppTextField`).
11. Do not introduce unnecessary multilingual infrastructure or replace existing localization mechanisms (`l10n/` ARB + generated `app_localizations*.dart`).
12. All redesign decisions must prioritize a **polished, native-feeling Persian mobile experience**.

### C. Mapping to existing implementation (for reference)
| Constraint | Existing implementation |
|---|---|
| Flutter + Dart | `mobile/pubspec.yaml` SDK `^3.13.5` |
| Riverpod | `flutter_riverpod ^3.4.3`, providers per feature |
| GoRouter | `mobile/lib/app/router.dart` `createRouter(...)` |
| Locale `fa_IR` | `AppConfig.locale` in `mobile/lib/app/constants.dart` |
| RTL | `Directionality(rtl)` in `TestP1App.build` |
| Vazirmatn font | `pubspec.yaml` `fonts` + `AppTypeScale.fontFamily` |
| Persian digits | `core/utils/persian_numbers.dart` |
| Jalali dates | `core/utils/jalali_dates.dart` (`shamsi_date`) |
| Localization | `mobile/lib/l10n/app_fa.arb` + generated `app_localizations*.dart` |

