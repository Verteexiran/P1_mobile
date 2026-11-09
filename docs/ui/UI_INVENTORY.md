# UI INVENTORY — Test-P1 (mobile)

Generated from source code at `C:\Users\Salar_vljd\Desktop\1\Test-P1\mobile\lib`.
Package name: `test_p1`. Farsi-first, right-to-left app.

---

## 1. APP OVERVIEW

**Purpose of the app**
A personal health-record tracking app (Farsi-first, right-to-left). It lets users sign up/sign in, record health metrics locally (blood pressure, heart rate, glucose, weight, SpO2, temperature, steps, sleep), sync with a backend, view weekly reports and trends, connect phone health stores and smart watches, and chat with an AI assistant for general (non-diagnostic) information. The app is offline-first: records are stored locally in SQLite and synced when a session is active.

**Platforms**
Android and iOS (declared via `flutter_launcher_icons` and `flutter_native_splash` with `android: true, ios: true`). Minimum Android SDK 21.

**State management**
Riverpod (`flutter_riverpod: ^3.4.3`). Providers are used throughout for auth session, theme, dashboard, onboarding, profile, records, sync, connected devices, AI chat, insights, and server check. The root uses `UncontrolledProviderScope` with a single `ProviderContainer`.

**Router**
go_router (`^18.0.2`). A single `GoRouter` built once per container in `main.dart`/`app.dart`. Auth routes are top-level (reachable only while signed out); the four main tabs plus `/onboarding` live in a `StatefulShellRoute` so each tab keeps its own stack. A session gate (`redirect`) blocks signed-out users from the shell and blocks signed-in users from auth screens.

**Local database**
`sqflite: ^2.4.4+1` with `path` and `path_provider`. Local models live under `mobile\lib\features\records\data\` (`health_record_local.dart`, `health_record_repository.dart`, `records_providers.dart`, `records_owner.dart`). Sync metadata store under `mobile\lib\core\database\sync_meta_store.dart`.

**Backend**
HTTP client `dio: ^5.11.1` (`mobile\lib\core\network\api_client.dart`). Profile DTOs in `mobile\lib\core\network\profile_dtos.dart`. The app never writes to the OS health store (read-only bridge: `health: ^13.3.2` for Health Connect on Android, HealthKit on iOS).

**Key dependencies (from pubspec.yaml)**
- `flutter_riverpod: ^3.4.3` — state management
- `go_router: ^18.0.2` — routing
- `intl: ^0.20.3` — localization
- `shamsi_date: ^1.1.1` — Jalali/Persian dates
- `dio: ^5.11.1` — HTTP client
- `flutter_secure_storage: ^11.2.0` — token storage
- `sqflite: ^2.4.4+1`, `path`, `path_provider` — local DB
- `fl_chart: ^1.2.0` — charts

---

## 2. NAVIGATION AND ROUTES

**Routes declared in `mobile\lib\app\router.dart`** (`createRouter`):

| Path | Screen widget | Inside bottom-nav shell? | Protected by session gate? |
|------|---------------|--------------------------|----------------------------|
| `/auth/welcome` | `WelcomeScreen` | No | No (auth-only; signed-in redirected to `/home`) |
| `/auth/signup` | `SignUpScreen` | No | No |
| `/auth/verify` | `OtpScreen` | No | No |
| `/auth/login` | `LoginScreen` | No | No |
| `/onboarding` | `OnboardingScreen` | Yes (branch) | Yes |
| `/home` | `HomeScreen` | Yes (branch 0) | Yes |
| `/home/records` | `RecordsListScreen` | Yes (nested under home) | Yes |
| `/home/records/new` | `ManualEntryScreen` | Yes (nested under home) | Yes |
| `/insights` | `InsightsScreen` | Yes (branch 1) | Yes |
| `/ai` | `AiScreen` | Yes (branch 2) | Yes |
| `/reports` | `ReportsTab` | Yes (branch 4) | Yes |
| `/profile` | `ProfileScreen` | Yes (branch 3) | Yes |
| `/auth/profile-load-error` | `_ProfileLoadErrorScreen` | No | Yes |
| `/dev/gallery` | `GalleryScreen` | No | Yes (debug only, `kDebugMode`) |
| `/dev/server-check` | `ServerCheckScreen` | No | Yes (debug only, `kDebugMode`) |

**Session gate logic** (`router.dart` `redirect`):
- Signed-in user on an auth route → redirected to `/home`.
- Signed-out/restoring user on a protected shell route → redirected to `/auth/welcome`.
- Otherwise allowed.

**Bottom navigation** (`mobile\lib\app\app_shell.dart`, `AppShell.destinations`)

The app is RTL, so "right-to-left" visual order means the first tab appears on the right edge. The `destinations` list order is:

| List position (RTL visual: right→left) | Branch index | Path | Label key | Outline icon | Selected icon |

---

## 3. SCREENS

### 3.1 Auth screens

#### 3.1.1 WelcomeScreen — `mobile\lib\features\auth\welcome_screen.dart`
**Purpose:** Signed-out landing screen: create account, sign in, or use Google/Apple social sign-in.
**Layout:** `AppScaffold(showAppBar: false)`. SingleChildScrollView > Column(stretch): spacer (section=48), Image.asset logo (120x120), app name Text (h2, center), welcome title (h3, center), welcome body (small, center), spacer (section), AppButton primary (sign up), AppButton secondary (login), `SocialSignInRow`, spacer (xl).

#### 3.1.2 SignUpScreen — `mobile\lib\features\auth\sign_up_screen.dart`
**Purpose:** Account creation: email OR phone plus password (POST /auth/signup). Exactly one identifier per request.
**Layout:** `AppScaffold(title: authSignUpTitle)` with leading back IconButton (arrow_forward, 56px min). SingleChildScrollView > Column(stretch): subtitle (small), `IdentifierModeSwitch`, AppTextField (identifier, email/phone keyboard), `PasswordField`, inline `FriendlyError` on failure, AppButton primary (continue, loading while pending), row: "have account?" text + text button (login).
**User actions:** Toggle identifier mode (email/phone). Type identifier/password. Errors clear on edit. Tap continue → submits; on success navigates to `/auth/verify`. Tap login → `/auth/login`.
**States:** Loading (button spinner), error (FriendlyError with server failure message), success (auto-navigate to verify).
**Text keys:** `authSignUpTitle`, `authSignUpSubtitle`, `authModeEmail`, `authModePhone`, `authEmailField`, `authPhoneField`, `errorTitle`, `errorRetry`, `authContinue`, `authHaveAccount`, `authLoginButton`, `authBack`, plus validator messages.
**Known visual problems:** None notable.

#### 3.1.3 LoginScreen — `mobile\lib\features\auth\login_screen.dart`
**Purpose:** Email-or-phone + password sign-in (POST /auth/login).
**Layout:** `AppScaffold(title: authLoginTitle)` with leading back IconButton. SingleChildScrollView > Column(stretch): subtitle (small), `IdentifierModeSwitch`, AppTextField, `PasswordField`, inline `FriendlyError` on failure, AppButton primary (login, loading while pending), row: "no account?" text + text button (sign up), `SocialSignInRow`.
**User actions:** Same pattern as SignUp. Tap login → submits; session gate redirects to `/home` on success. Tap sign up → `/auth/signup`.
**States:** Loading (button spinner), error (FriendlyError).
**Text keys:** `authLoginTitle`, `authLoginSubtitle`, `authModeEmail`, `authModePhone`, `authEmailField`, `authPhoneField`, `errorTitle`, `errorRetry`, `authLoginButton`, `authNoAccount`, `authSignUpButton`, `authBack`.
**Known visual problems:** None notable.

#### 3.1.4 OtpScreen — `mobile\lib\features\auth\otp_screen.dart`
**Purpose:** Six-digit code entry with a visible 60-second resend cooldown.
**Layout:** `AppScaffold(title: authOtpTitle)` with leading back IconButton. If `!state.ready`: `EmptyState` (pin icon, authOtpTitle, authErrorNotFound, sign-up button). Else SingleChildScrollView > Column(stretch): sent message (body), valid-for hint (small), AppTextField (code, number keyboard, autofocus), inline `FriendlyError`, AppButton primary (verify, loading while pending), AppButton secondary (resend cooldown or resend), AppButton text (edit info → `/auth/signup`).
**User actions:** Type 6-digit code. Errors clear on edit. Tap verify → submits; session gate opens on success. Tap resend (disabled during cooldown). Tap edit info → `/auth/signup`. Tap back → `/auth/signup`.
**States:** Loading (verify button spinner), not-ready empty state, error (FriendlyError), cooldown (resend disabled with seconds).
**Text keys:** `authOtpTitle`, `authErrorNotFound`, `authSignUpButton`, `authBack`, `authOtpSentEmail`, `authOtpSentPhone`, `authOtpValidFor`, `authOtpField`, `errorTitle`, `errorRetry`, `authVerifyButton`, `authResendCooldown`, `authResend`, `authOtpEditInfo`.
**Known visual problems:** None notable.

#### 3.1.5 ChangePasswordScreen — `mobile\lib\features\profile\change_password_screen.dart`
**Purpose:** Change password form (POST /auth/password/change): current, new, confirmation.
**Layout:** `AppScaffold(title: authChangePasswordTitle)`. SingleChildScrollView > Column(stretch, padding=lg): inline `FriendlyError` for server failure (wrong current wording), inline `FriendlyError` for mismatch, `AppCard` (padding=lg) containing 3 `AppTextField`s (current/new/confirm, obscure), Row: cancel (secondary, not expand) + save (primary, loading while pending).

### 3.2 Onboarding

#### 3.2.1 OnboardingScreen — `mobile\lib\features\onboarding\onboarding_screen.dart`
**Purpose:** One-time step-by-step welcome after first login. Asks contract profile fields (name, age, gender, height+unit, weight+unit). One question per step, every step skippable, progress bar, partial PATCH at end.
**Layout:** `AppScaffold`. Column(stretch): step indicator/progress (`AppProgressBar`), current step content (name/age/gender/height/weight text fields or chips), `AppButton` continue/submit.
**User actions:** Type answer / pick gender chip / pick unit chip. Tap continue (validates, records, advances). On last step tap submit → PATCH, then `onCompleted`. Skipping leaves field empty.
**States:** Loading (progress bar reflects answers), no error/empty states (all steps optional).
**Text keys:** `onboardingProgressSteps`, plus field labels reused from profile (`profileName`, `profileAge`, `profileGender`, `profileHeight`, `profileWeight`, `genderFemale`, `genderMale`, units `cm`, `kg`).
**Known visual problems:** None notable.

### 3.3 Home tab

#### 3.3.1 HomeScreen — `mobile\lib\features\home\home_screen.dart`
**Purpose:** Home tab: latest local values (gauges) above record entry points.
**Layout:** `AppScaffold(title: homeTitle)`. SingleChildScrollView > Column(stretch, horizontal page padding): optional `StatusPill` offline (gentleError), optional `FriendlyError` with retry, optional summary caption (center), `LatestValuesCard`, AppButton primary (recordsAddNew → `/home/records/new`), AppButton secondary (recordsViewAll → `/home/records`).

### 3.4 Insights tab

#### 3.4.1 InsightsScreen — `mobile\lib\features\insights\insights_screen.dart`
**Purpose:** F07 Insights tab: a trend card for one metric over a selectable range (7/30/90 days). Shows chart, trend word, coverage, personal baseline, or "insufficient data"/error — never a medical guess.
**Layout:** `AppScaffold(title: insightsTitle)`. ListView (horizontal page padding, vertical md): `_Picker` (metric dropdown + range picker), chart card (`AppCard`), trend/stat rows (`_Row`), `_Baseline`, `_NoData` when empty.
**User actions:** Pick metric (8 options). Pick range (7/30/90 days). On first frame, auto-loads default view.
**States:** Loading (controller state), error (FriendlyError), no data (`_NoData` with honest message), baseline present/missing.
**Text keys:** `insightsTitle`, `metricHeartRate`, `metricBloodPressure`, `metricGlucose`, `metricWeight`, `metricSpo2`, `metricTemperature`, `metricSteps`, `metricSleep`, `insightsRange7`, `insightsRange30`, `insightsRange90`, `insightsChange`, `insightsAvg`, `insightsMin`, `insightsMax`, `insightsCount`, `insightsCoverage`, `insightsBaseline`, `insightsNoBaseline`, `insightsNoDataTitle`, `insightsNoDataBody`.
**Known visual problems:** `_Row` uses `Row` with `Expanded(label)` + `Text(value)` — in RTL, label/value order may need review but no hard-coded L/R alignment found.

### 3.5 AI tab

#### 3.5.1 AiScreen — `mobile\lib\features\ai\ai_screen.dart`
**Purpose:** F08 AI tab: status gate first, then backend-contract chat. Uses `GET /ai/status` and `POST /ai/messages`. Assistant bubbles (Berry soft tint), user bubbles (Sky soft tint). Fixed disclaimer under chat: general info, not a doctor.
**Layout:** `AppScaffold(title: aiTitle, padded: false)`. Body switches on `st.gate`: `AiGate.loading` → `_Loading` (circular progress + text), `AiGate.unavailable` → `EmptyState`, `AiGate.ready` → `_Chat` (scrolling bubble list + input bar + send button) + `_Disclaimer` fixed at bottom.
**User actions:** Type message in TextField (maxLines 4). Tap send (56px button) or submit on send action. Tap retry status / clear error.
**States:** Loading (`_Loading`), unavailable (`EmptyState`), ready (chat), sending (send button shows spinner), error (inline FriendlyError).
**Text keys:** `aiTitle`, `aiLoading`, `aiUnavailableTitle`, `aiUnavailableBody`, `aiInputHint`, `aiSend`, `aiDisclaimer`.
**Known visual problems:** None notable.

### 3.6 Reports tab

#### 3.6.1 ReportsTab — `mobile\lib\features\reports\presentation\reports_tab.dart`
**Purpose:** Reports tab: lists the weekly report and opens it on tap.
**Layout:** `AppScaffold(title: reportsTitle)`. ListView: spacer (md), `ListTile` (title weeklyReportItem, trailing `Icons.chevron_left`, onTap pushes `WeeklyReportScreen` via MaterialPageRoute), spacer (md).
**User actions:** Tap list tile → navigate to WeeklyReportScreen.
**States:** Static list (single item).
**Text keys:** `reportsTitle`, `weeklyReportItem`.
**Known visual problems:** Trailing icon `Icons.chevron_left` points left, which is directionally ambiguous in an RTL app. The list has a single sparse item with large vertical spacing — contributes to a "white area" above the bottom bar.


### 3.7 Profile tab

#### 3.7.1 ProfileScreen — `mobile\lib\features\profile\profile_screen.dart`
**Purpose:** Profile tab: reads `GET /profile`, shows contract fields with Persian digits and Jalali timestamp, offers edit / change password / sign out. Shows connected devices summary and sync card.
**Layout:** `AppScaffold(title: profileTitle)` with `actions: [ThemeToggleButton]` (top-left in RTL). SingleChildScrollView > Column(stretch, padding=lg): loading (Center + CircularProgressIndicator), error (`FriendlyError` with retry), empty (`EmptyState`), else: `AppCard` (padding=lg) with `_row` label/value rows (name, age, gender, height, weight, email, phone, updated), AppButton primary (edit), AppButton secondary (change password), `AppCard` onTap (connected devices summary: title + status pill), `SyncStatusCard`, two spacers, AppButton text (logout → confirm dialog → signOut).
**User actions:** Tap edit → push `ProfileEditScreen`. Tap change password → push `ChangePasswordScreen`. Tap connected devices card → push `ConnectedDevicesScreen`. Tap logout → confirm `AlertDialog` (secondary/cancel + confirm) → sign out (clears tokens even if server revoke fails).
**States:** Loading (center spinner), error (`FriendlyError` with retry), empty (`EmptyState`), data (profile card + actions).
**Text keys:** `profileTitle`, `profileName`, `profileAge`, `profileGender`, `profileHeight`, `profileWeight`, `profileEmail`, `profilePhone`, `profileUpdated`, `profileNotSet`, `profileEdit`, `profileChangePassword`, `connectedDevicesTitle`, `connectedStatusConnected/NotConnected/NeedsPermission/Unavailable`, `authLogout`, `errorTitle`, `errorBody`, `errorRetry`, `syncCardTitle`, etc. (via SyncStatusCard).
**Known visual problems:** `_row` label uses `CrossAxisAlignment.start` on a `Row` — in RTL this is start-aligned (correct). `Text` with `overflow: TextOverflow.ellipsis` and `maxLines: 1` on both label and value — long values may be clipped silently.

#### 3.7.2 ProfileEditScreen — `mobile\lib\features\profile\profile_edit_screen.dart`
**Purpose:** Profile edit form: name, age, gender, height+unit, weight+unit. Saving runs a diff through `ProfileController.save` and reports fresh profile via `onSaved`.
**Layout:** `AppScaffold`. SingleChildScrollView > Column(stretch): section labels (`_sectionLabel`), `AppTextField`s (name, age, height, weight), gender chips (`_chip`), unit chips (`_chip` Wrap for height/weight units), inline `FriendlyError` on validation error, Row: cancel (secondary, not expand) + save (primary, loading while saving).
**User actions:** Type fields. Pick gender chip. Pick unit chips. Tap save → validates (ProfileValidators), saves, `onSaved(profile)`, pop. Tap cancel → pop.
**States:** Saving (button spinner), validation error (FriendlyError).
**Text keys:** `profileName`, `profileAge`, `profileGender`, `profileHeight`, `profileWeight`, `profileHeightUnit`, `profileWeightUnit`, `authCancel`, `authSave`, `genderFemale`, `genderMale`, `cm`, `kg`, plus validator messages.
**Known visual problems:** None notable.

#### 3.7.3 ConnectedDevicesScreen — `mobile\lib\features\profile\connected_devices_screen.dart`
**Purpose:** Shows phone health-store access and available smartwatch brands. Connect/import/disconnect actions.
**Layout:** `AppScaffold(title: connectedDevicesTitle)`. SingleChildScrollView > Column(stretch, padding=md): `_buildPhoneCard` (AppCard: phone title, status pill, platform, origin, record count, connect error/import error/import result, connect button, import button), `_buildWatchCard` (AppCard: watch title, intro, per-brand rows), `_buildDisconnectButton` (disconnect error, disconnect button).

### 3.8 Records

#### 3.8.1 RecordsListScreen — `mobile\lib\features\records\records_list_screen.dart`
**Purpose:** F05: paged, fully offline list of the signed-in owner's local records. Infinite scroll near the end.
**Layout:** `AppScaffold`. ListView (scroll controller for loadMore): day group headers (`_DayGroup`: day Text + per-record `AppCard`s), empty state (`EmptyState`). Each record `AppCard` (padding=md): Row: Expanded Column (metric label bodyMedium, value+unit small textSubtle), StatusPill (synced/rejected/pending) with reject reason text (TextAlign.end, error color).
**User actions:** Scroll near bottom → `loadMore()`. No pull-to-refresh.
**States:** Loading (controller state), empty (`EmptyState`), rejected records (gentleError pill + reason), pending (schedule pill).
**Text keys:** `recordsTitle`, `metricHeartRate`, `metricBloodPressure`, `metricGlucose`, `metricWeight`, `metricSpo2`, `metricTemperature`, `metricSteps`, `metricSleep`, sync status labels (`syncDeviceStatusSynced/Rejected/Pending/Unknown/Error/Stale`).
**Known visual problems:** Reject reason `Text` uses `textAlign: TextAlign.end` — hard-coded end alignment (redundant in RTL but not incorrect). Record cards don't show the measured date prominently.

#### 3.8.2 ManualEntryScreen — `mobile\lib\features\records\manual_entry_screen.dart`
**Purpose:** F05: hand entry of one health record, stored locally only. No network, no unit conversion, no clinical judgement — technical validation only.
**Layout:** `AppScaffold`. SingleChildScrollView > Column: metric picker, value field, hours/minutes (sleep), secondary field (blood pressure), unit field, note field, date/time picker row (`_DateTimeRow`: event icon + Jalali date Text + pick date/time TextButtons), implausible hint (`_ImplausibleHint`, non-blocking), save button.
**User actions:** Pick metric. Type value/unit/note. Pick date/time (Jalali). Tap save → validates (RecordsValidators), stores locally. Implausible values show a calm hint but never block saving.
**States:** Validation errors (inline AppTextField errorText), implausible hint (calm info row), saving (controller).
**Text keys:** `recordsTitle`, `recordsValue`, `recordsSystolic`, `recordsUnit`, `recordsNote`, `recordsNoteHint`, `recordsPickDate`, `recordsPickTime`, `recordsSave`, `recordsErrorRequired`, `recordsErrorTooLong`, `recordsErrorInvalidNumber`, `recordsErrorNeedsValue`, `recordsErrorSaveFailed`, metric labels.
**Known visual problems:** `_DateTimeRow` uses a `Container` with `borderRadius: textField` and `border` — visually similar to a text field but is a read-only display + buttons. The two `TextButton`s (pick date/pick time) sit inline after an `Expanded` Text which can compress the date text.

### 3.9 Dev / debug screens

#### 3.9.1 GalleryScreen — `mobile\lib\features\dev_gallery\gallery_screen.dart`
**Purpose:** Debug-only screen that shows every component in every state. Route only registered when `kDebugMode`.
**Layout:** `AppScaffold(showAppBar: false, padded: false)`. Column: top bar (back IconButton 56px + gallery title h3), Divider, Expanded > SingleChildScrollView > `GallerySections()`.
**User actions:** Tap back → `maybePop()`.
**Text keys:** `galleryBack`, `galleryTitle`.
**Known visual problems:** Debug-only, not in release.

#### 3.9.2 ServerCheckScreen — `mobile\lib\features\dev_server_check\server_check_screen.dart`
**Purpose:** Debug-only screen that calls `GET /health` and `GET /ready`. Shows each result, latency, X-Request-ID.
**Layout:** `AppScaffold(title: serverCheckTitle)`. ListView: body text (small, muted), AppButton primary (run, loading while running), `_ProbeCard` ×2 (health, ready), optional `FriendlyError` on failure.
**User actions:** Tap run → `check()`.
**States:** Running (button spinner), not run (`serverCheckNotRun`), ok/failed (StatusPill), error (`FriendlyError`).
**Text keys:** `serverCheckTitle`, `serverCheckBody`, `serverCheckRun`, `serverCheckHealth`, `serverCheckReady`, `serverCheckNotRun`, `serverCheckOk`, `serverCheckFailed`, `serverCheckLatency`, `serverCheckRequestId`, `errorTitle`, `errorRetry`.
**Known visual problems:** Debug-only, not in release.

#### 3.9.3 _ProfileLoadErrorScreen — in `mobile\lib\app\router.dart`
**Purpose:** Shown when the profile could not be loaded after sign-in. Never shows Home.
**Layout:** `AppScaffold` with `FriendlyError` (title, body, retry → `getProfile()`; on ok → `/home` or `/onboarding`, on err → stay).

---

## 4. REUSABLE COMPONENTS

All components live under `mobile\lib\design_system\components\`. Usages below were found by searching `lib` for each class name.

### 4.1 AppScaffold — `app_scaffold.dart`
**Constructor:** `AppScaffold({required Widget body, String? title, Widget? leading, List<Widget>? actions, Widget? bottomNavigationBar, Widget? floatingActionButton, bool showAppBar = true, bool padded = true})`
**Look & feel:** `Scaffold` with `backgroundColor: tokens.background`. AppBar (when title present) with a 1px hairline `borderWidth` bottom in `tokens.outline`. `SafeArea` (bottom always; top only when no app bar). Body wrapped in `Padding(horizontal: pageHorizontal=20)` when `padded`. Optional `bottomNavigationBar` / `floatingActionButton`.
**Usages:** Used by nearly every screen: Welcome, SignUp, Login, Otp, Home, Insights, AI, Profile, ProfileEdit, ConnectedDevices, RecordsList, ManualEntry, ReportsTab, Onboarding, ChangePassword, Gallery, ServerCheck, _ProfileLoadErrorScreen, _RouteNotFoundScreen. `WeeklyReportScreen` uses bare `Scaffold` instead (inconsistency).

### 4.2 AppButton — `app_button.dart`
**Constructor:** `AppButton({required String label, required VoidCallback? onPressed, AppButtonVariant variant = primary, bool isLoading = false, IconData? icon, bool expand = true, String? semanticLabel})`
**Enum:** `AppButtonVariant { primary, secondary, text }`
**Look & feel:** `ConstrainedBox(minHeight: 64 = buttonMinHeight)`, `Material` with `BorderRadius.circular(16 = button)`, border `1px`. Primary: fill `tokens.primary`, foreground `tokens.background`. Secondary: fill `tokens.surfaceElevated`, foreground `tokens.primary`, border `tokens.outlineStrong`. Text: transparent fill. `Semantics(button: true, enabled, label)`. Loading shows `CircularProgressIndicator` 20×20 strokeWidth 2 + label via `FittedBox` scaleDown. `textAlign: TextAlign.center`, `maxLines: 1`, `overflow: ellipsis`. Padding `xl` horizontal / `lg` vertical. Icon size 22. Label style `bodyMedium`.

### 4.4 AppProgressBar — `app_progress_bar.dart`
**Constructor:** `AppProgressBar({required double value, double total = 1, Color? color, Color? trackColor, String? semanticLabel})`
**Look & feel:** `ClipRRect(borderRadius: pill=999)`, `Stack`: track `Container(height: 8 = progressBarHeight, color: tokens.surfaceSunken)`, fill `AnimatedContainer(height: 8, width: maxWidth * ratio, color: tokens.success)`. `Semantics(label, value: 'NN%')`. Clamps value to [0, total].
**Usages:** Onboarding (progress), SyncStatusCard (on Home, syncing).

### 4.5 AppTextField — `app_text_field.dart`
**Constructor:** `AppTextField({required String label, TextEditingController? controller, String? hint, String? helperText, String? errorText, ValueChanged<String>? onChanged, ValueChanged<String>? onSubmitted, TextInputType? keyboardType, TextInputAction? textInputAction, int maxLines = 1, bool enabled = true, FocusNode? focusNode, bool obscureText = false, Widget? suffix, bool autofocus = false})`
**Look & feel:** `Column(stretch)`: `AnimatedContainer` 4px soft ring (`primarySoft` when focused), `TextField` with `fillColor: tokens.surfaceSunken`, border radius `12 = textField`, border `1px` outline (`outline` focused `primary` width 2, error `error`). Error text coral (`tokens.error`). Style `body`, `tokens.text`. `cursorColor: tokens.primary`. `helperText`, `suffixIcon`.
**Usages:** SignUp (identifier, password via PasswordField wrapper), Login (identifier, password), Otp (code), ProfileEdit (name, age, height, weight), ManualEntry (value, hours, minutes, secondary, unit, note), ChangePassword (current/new/confirm), Onboarding (name, age, height, weight).

### 4.6 EmptyState — `empty_state.dart`

### 4.7 FriendlyError — `friendly_error.dart`
**Constructor:** `FriendlyError({required String title, required String message, VoidCallback? onRetry, String? retryLabel})`
**Look & feel:** `Container(width: infinity, padding: lg, color: tokens.errorSoft, border: tokens.error alpha 0.45 width 1, radius: card=20)`. Column(crossAxis start): Row [Icon info_outline 24 error, spacer md, Expanded Column(title bodyMedium error, message small textMuted)], optional [spacer md, AppButton text(retryLabel, refresh icon, expand=false)].
**Usages:** Home, SignUp, Login, Otp, Profile, ProfileEdit, ChangePassword, ServerCheck, _ProfileLoadErrorScreen.

### 4.8 HealthGauge — `health_gauge.dart`
**Constructor:** `HealthGauge({required String metricKey, required String label, required String valueText, String? unit, MetricBand band = unknown, MetricStatus? status, String? bandLabel, VoidCallback? onTap, double size = 84})`
**Look & feel:** `SizedBox(size×size) > Stack(clipBehavior: Clip.none)`: `AnimatedContainer(circle, Border.all(ringColor, stroke=6))`, Center `FittedBox(scaleDown)` _GaugeCenter (value 18px w700 center ellipsis + unit caption center ellipsis). Optional badge `Align(bottomStart)`: 18×18 circle `surfaceElevated` + border ringColor 1.5px + icon 12px ringColor. Colors from `MetricStatus`: normal=success, attention=warning, danger=error, none=outlineStrong. Badge icons: normal=check, attention=priority_high, danger=error_outline, none=null.
**Geometry:** diameter 84, stroke 6, badge 18, badgeIcon 12.
**Usages:** `LatestValuesCard` (on Home) renders `HealthGauge` per metric in a 3-per-row Wrap.

### 4.9 StatusPill — `status_pill.dart`
**Constructor:** `StatusPill({required String label, required IconData icon, StatusTone tone = neutral})`
**Enum:** `StatusTone { neutral, primary, success, gentleError, berry }`
**Look & feel:** `Container(padding: horizontal md=12, vertical sm=8, radius: pill=999, border: foreground alpha 0.35 width 1)`. Row(min): `Icon(16, foreground)`, spacer xs, `Flexible(Text(1 label, smallMedium, foreground, maxLines 1, ellipsis))`. Tones: neutral(textMuted/surfaceElevated), primary(primary/primarySoft), success(success/successSoft), gentleError(error/errorSoft), berry(berry/berrySoft).
**Usages:** Home (offline pill), Insights (trend word), Profile (connected status pill), ProfileScreen (connected devices summary pill), RecordsList (synced/rejected/pending pill), ServerCheck (_ProbeCard state word), ConnectedDevices (watch row capability pill).


---

## 5. DESIGN TOKENS AND THEME

All tokens live in `mobile\lib\design_system\tokens.dart`; theme assembly in `mobile\lib\design_system\theme.dart`.

### 5.1 Color palette

**Dark palette** (`darkThemeTokens()`, the default/shipped palette since the app is dark-first):

| Role | Hex | Notes |
|------|-----|-------|
| background | `#0B1220` | Scaffold background |
| surface | `#111A2E` | Card / panel surface |
| surfaceElevated | `#1A2540` | Raised surface |
| surfaceSunken | `#0F172A` | Input field fill |
| outline | `#243049` | Default borders |
| outlineStrong | `#475569` | Stronger borders |
| text | `#F1F5F9` | Primary text |
| textMuted | `#CBD5E1` | Muted text |
| textSubtle | `#94A3B8` | Subtle text |
| disabled | `#475569` | Disabled state |
| primary | `#60A5FA` | Sky (brand) |
| primaryPressed | `#3B82F6` | Pressed state |
| primarySoft | `#1E3A5F` | Light tint fill |
| success | `#22C55E` | Leaf (normal gauge) |
| successSoft | `#123524` | Light tint fill |
| warning | `#FBBF24` | Amber (attention gauge) |
| warningSoft | `#3A2A10` | Light tint fill |
| danger | `#EF4444` | Danger gauge |
| dangerSoft | `#3B1D22` | Light tint fill |
| error | `#F87171` | Coral error (never harsh red) |
| errorSoft | `#3B1D22` | Light tint fill |
| berry | `#A855F7` | AI / extra |
| berrySoft | `#2E1A47` | Light tint fill |
| scrim | `#CC05080F` | Modal/sheet scrim |

**Light palette** (`lightThemeTokens()`):

| Role | Hex |
|------|-----|
| background | `#FFFFFF` |
| surface | `#F8FAFC` |
| surfaceElevated | `#FFFFFF` |
| surfaceSunken | `#F1F5F9` |
| outline | `#E2E8F0` |
| outlineStrong | `#94A3B8` |
| text | `#0F172A` |
| textMuted | `#475569` |
| textSubtle | `#94A3B8` |
| disabled | `#CBD5E1` |
| primary | `#3B82F6` |
| primaryPressed | `#1D4ED8` |
| primarySoft | `#DBEAFE` |
| success | `#22C55E` |
| successSoft | `#DCFCE7` |
| warning | `#F59E0B` |
| warningSoft | `#FEF3C7` |
| danger | `#DC2626` |
| dangerSoft | `#FEE2E2` |
| error | `#F87171` |
| errorSoft | `#FEE2E2` |
| berry | `#A855F7` |
| berrySoft | `#F3E8FF` |
| scrim | `#CC05080F` |

Named roles map to: primary (Sky brand), surface (cards), text (primary), error (coral), success (leaf), warning (amber), danger (red), berry (AI). `error` is coral `#F87171` deliberately "never a harsh red".

### 5.2 Typography

Single family: **Vazirmatn** (Farsi glyphs). Weights: 400 (Regular), 500 (Medium), 700 (Bold). Font files: `assets/fonts/Vazirmatn-Regular.ttf`, `Vazirmatn-Medium.ttf`, `Vazirmatn-Bold.ttf`.

Named text styles (`AppTypeScale` in tokens.dart):

| Style | Size | Height | Weight | LetterSpacing | Use |
|-------|------|--------|--------|---------------|-----|
| h1 | 40 | 48/40 | w700 | — | App name on Welcome |
| h2 | 32 | 40/32 | w700 | — | Section titles |
| h3 | 24 | 32/24 | w500 | — | Screen titles, cards |
| h4 | 19 | 28/19 | w600 | — | Card titles, sync title |
| body | 18 | 28/18 | w400 | 0.18 | Body text |
| bodyMedium | 18 | 28/18 | w500 | 0.18 | Label/value rows |
| small | 16 | 24/16 | w400 | — | Small text |
| smallMedium | 16 | 24/16 | w500 | — | Small emphasized |
| caption | 14 | 20/14 | w400 | — | Captions (floor, not for must-read) |

14 px is the floor, reserved for captions the user does not have to read to proceed.

### 5.3 Spacing scale (base unit 4)

| Token | Value | Use |
|-------|-------|-----|
| xs | 4 | — |
| sm | 8 | — |
| md | 12 | — |
| lg | 16 | — |
| xl | 24 | — |
| xxl | 32 | — |
| section | 48 | Major section spacer |
| huge | 64 | — |
| pageHorizontal | 20 | Horizontal page padding |

### 5.4 Corner radii (`AppRadii`)

| Token | Value | Use |
|-------|-------|-----|
| textField | 12 | Input fields |
| button | 16 | Buttons |
| card | 20 | Cards |
| modal | 28 | Dialogs |
| pill | 999 | Pills / progress bar |

### 5.5 Elevation / shadows

No drop shadows are used. Elevation is expressed by a lighter surface color plus a 1px hairline border (`AppSizes.borderWidth = 1`). Dark theme: surface > background. AppBar has a 1px `outline` bottom border.

### 5.6 Icon sizes

- Navigation bar icons: 24 (from `navigationBarTheme`)
- AppButton icon: 22
- StatusPill icon: 16
- HealthGauge badge icon: 12

---

## 6. LOCALIZATION AND TEXT

**ARB files:** Only one locale file exists: `mobile\lib\l10n\app_fa.arb`. No other ARB files (e.g. `app_en.arb`) are present. The generated code is in `mobile\lib\l10n\gen\` (`app_localizations.dart`, `app_localizations_fa.dart`).

**Key counts (app_fa.arb):**
- Translatable string-value keys: **379** (excluding `@@locale`, and the metadata fields `description` ×3 and `type` ×23 which belong to placeholder placeholder definitions, not translations).
- Placeholder keys (`@...`, object values with `placeholders`): **21** (e.g. `@authErrorRateLimited`, `@connectedImportDone`, `@timeAgoHours`).
- Total entries including `@@locale`: ~401.

**Groups by feature prefix (string-value keys):**

| Prefix | Count | Example keys |
|--------|-------|--------------|
| auth | 60 | authLoginTitle, authSignUpButton, authOtpField, authErrorWrongCurrent, authResendCooldown |
| connected | 47 | connectedDevicesTitle, connectedConnect, connectedErrPermissionPartial, connectedBrandApple |
| sync | 44 | syncCardTitle, syncNow, syncOffline, syncSyncing, syncRejectDuplicate |
| profile | 27 | profileTitle, profileName, profileEdit, profileLogout |
| records | 27 | recordsTitle, recordsSave, recordsValue, recordsErrorRequired |
| insights | 22 | insightsTitle, insightsRange7, insightsAvg, insightsNoDataTitle |
| weeklyReport | 15 | weeklyReportTitle, weeklyReportPeriod, weeklyReportDisclaimer |
| serverCheck | 10 | serverCheckTitle, serverCheckRun, serverCheckLatency |
| ai | 15 | aiTitle, aiLoading, aiDisclaimer, aiUnavailableTitle |
| metric | 8 | metricHeartRate, metricBloodPressure, metricWeight, metricUnknown |
| nav | 5 | navHome, navInsights, navAi, navProfile, navReports |
| status | 5 | statusSynced, statusPending, statusFailed |
| dashboard | 5 | dashOffline, dashSummary7, dashLatestTitle |
| sleep | 3 | sleepDurationLabel, sleepEndLabel, sleepStartLabel |
| gender | 2 | genderFemale, genderMale |
| timeAgo | 2 | timeAgoHours, timeAgoMinutes |
| onboarding | 12 | onboardingProgressSteps, onboardingTitle, onboardingName |
| error | 14 | errorTitle, errorBody, errorRetry |
| button | 4 | buttonPrimary, buttonSecondary, buttonText, buttonCancel |
| routeNotFound | 2 | routeNotFoundTitle, routeNotFoundBody |
| themeToggle | 1 | themeToggleTooltip |
| backToHome | 1 | backToHome |
| appTitle | 1 | appTitle |
| timeJustNow | 1 | timeJustNow |
| misc (devices, edit, emptyGeneric, field, gallery, gauge, progressLabel) | ~68 | devicesTitle, galleryTitle, gaugeNormal, fieldLabel, progressLabel |

**Unused keys (present in app_fa.arb but no `l10n.X`/`l.X`/`sl.X` reference found in Dart):** 61 keys. Notable ones:

- `appTitle` — app name is hard-coded via `AppConfig.appName`, not localized.
- `buttonCancel` — cancel uses `authCancel` instead.
- `connectedDisconnectBody`, `connectedDisconnectTitle`, `connectedIntroTitle`, `connectedOpenSettings`, `connectedSheetBody` — disconnect/sheet copy not referenced.
- `dashLoading`, `dashUpdated`, `homeEmptyBody`, `homeEmptyTitle`.

---

## 7. DATA THE UI SHOWS

**HealthRecordLocal** (`mobile\lib\features\records\data\health_record_local.dart`)
Used by: HomeScreen (via `LatestValuesCard`), RecordsListScreen, ManualEntryScreen.
Fields used by UI: `metricType`, `valueNum`, `valueNumSecondary`, `unit`, `measuredAtUtc`, `syncState`, `syncRejectReason`.

**WeeklyReport / WeeklyReportResult / WeeklyMetricBlock / WeeklyLimitation** (`mobile\lib\features\reports\domain\weekly_report.dart`)
Used by: WeeklyReportScreen.
Fields used: `report.blocks` (list of `WeeklyMetricBlock` with `metricType`, `count`, `unit`, `latestDisplay`), `report.limitations` (list of `WeeklyLimitation` with `code`, `percent`), `report.coveragePercent`, `report.reason` (`no_records` / `no_metric_blocks` / other).

**ProfileDto** (`mobile\lib\core\network\profile_dtos.dart`)
Used by: ProfileScreen, ProfileEditScreen, OnboardingScreen.
Fields used: `name`, `age`, `gender`, `height`, `heightUnit`, `weight`, `weightUnit`, `email`, `phone`, `updatedAt`, `isComplete`.

**ConnectedDevicesState / PhoneStatus / WatchBrandRow / WatchCapability / HealthPlatform** (`mobile\lib\core\features\connected_devices\connected_devices_state.dart`, `health_platform.dart`)
Used by: ConnectedDevicesScreen, ProfileScreen (summary pill).
Fields used: `platform`, `phoneStatus`, `phoneOriginLabel`, `phoneLastImportAt`, `phoneRecordCount`, `connectError`, `importError`, `importResult` (`newRecordCount`), `connecting`, `importing`, `watchRows` (each: `brand`, `capability`, `enabled`, `originLabel`, `lastImportAt`), `disconnectError`, `disconnecting`.

**SyncState / SyncRunSummary** (`mobile\lib\core\features\sync\sync_providers.dart`, `sync_controller.dart`)
Used by: SyncStatusCard (on Home and Profile).
Fields used: `isRunning`, `progress`, `summary` (`step`, `complete`), `signedIn`, `offline`, `errorCode`, `lastSyncAt`, `pendingCount`, `rejectedCount`.

**InsightTrendState / InsightTrendPoint / BaselineStats** (`mobile\lib\features\insights\insight_trend_controller.dart`)
Used by: InsightsScreen.

---

## 8. KNOWN UI ISSUES (from observed bugs)

### 8.1 Bottom navigation tab order
**File:** `mobile\lib\app\app_shell.dart` (`AppShell.destinations`)
**Issue:** The `destinations` list is not sorted by branch index. Order (right→left in RTL) is: home(index 0), insights(index 1), ai(index 2), **reports(index 4)**, **profile(index 3)**. So reports (index 4) appears in visual position 4 and profile (index 3) in visual position 5. Labels are resolved by index so they match correctly, but the visual left/right placement couples a higher branch index to an earlier visual slot. Confirm current tab order in code: rightmost = home, then insights, ai, reports, profile = leftmost.

### 8.2 Reports tab: white area above the bottom bar
**File:** `mobile\lib\features\reports\presentation\reports_tab.dart`
**Issue:** The `ReportsTab` body is a `ListView` containing a single `ListTile` (weekly report item) with `SizedBox(height: AppSpacing.md)` above and below. The content is short and does not fill the screen, leaving a large white/empty area above the bottom navigation bar. Cause: sparse single-item list with no scrolling fill / no expanded content. (Described only, not fixed per instructions.)

### 8.3 Smart watch card — clipped title and overlapping chip
**File:** `mobile\lib\features\profile\connected_devices_screen.dart` (`_buildWatchRow`)
**Issue:** Each watch brand row is a `Row` containing: `Icon(_brandIcon)` + `SizedBox(width: sm)` + `Expanded(child: Text(_brandLabel))` + `StatusPill(capabilityLabel)`. The brand `Text` is inside `Expanded` with no `maxLines`/`overflow`/`softWrap` constraint, so a long brand name plus the trailing `StatusPill` can cause the text to be clipped or the pill to overlap the text. On iOS-style (narrow) layouts this produces a yellow/black debug overflow stripe. The "Apple" title can be clipped by the chip.

### 8.4 Health Connect connect screen — partial permission error
**File:** `mobile\lib\features\profile\connected_devices_screen.dart` (`_connectErrorMessage`, `_importErrorMessage`)
**Issue:** When Health Connect grants only partial permissions, the error code `permissionPartial` maps to `l10n.connectedErrPermissionPartial`. The UI shows this as a coral error text line under the phone card. The wording communicates that only some categories were granted.

### 8.5 RTL alignment issues
**Files:** Multiple.
- `weekly_report_screen.dart`: many `Text` widgets hard-code `textDirection: TextDirection.rtl` (redundant given app-wide `Directionality`, but not incorrect).

---

## 9. ACCESSIBILITY AND RTL NOTES

**App-wide RTL lock** (`mobile\lib\app\app.dart`): The entire `MaterialApp.router` is wrapped in `Directionality(textDirection: AppConfig.textDirection /* TextDirection.rtl */, ...)`. `supportedLocales` is only `[Locale('fa','IR')]`. So every platform widget inherits RTL.

**Semantics usage:**
- `AppButton`: `Semantics(button: true, enabled: enabled, label: semanticLabel)` — every button is an accessible button with an optional custom semantic label.
- `ThemeToggleButton`: `Semantics(toggled: isDarkMode, label: themeToggleTooltip)`.
- `AppProgressBar`: `Semantics(label, value: 'NN%')`.
- `StatusPill`: no explicit Semantics (relies on label text).
- `IdentifierModeSwitch`, `_ModeSegment`, `_chip` (gender/unit/mode): `Semantics(button: true, selected:, label:)`.
- `HealthGauge`: semantics via `HealthGaugeGeometry`/`label`.
- Tooltips: `ThemeToggleButton.tooltip`, `AppBar` leading `tooltip` (authBack), `NavigationDestination.tooltip` (each tab label), `GalleryScreen` back `tooltip`, social auth buttons.

**Minimum tap targets:**
- `AppSizes.minTapTarget = 56` — enforced on `ThemeToggleButton` (56×56 square), `IdentifierModeSwitch` segments (`minHeight: 56`), `_chip` containers (`minHeight: 56`), `AppButton` (`minHeight: 64`), `NavigationBar` height 72.
- `AppSizes.buttonMinHeight = 64`.

**Directionality-following (good):**
- `EdgeInsetsDirectional.only(start:/end:)`, `EdgeInsetsDirectional.symmetric` used throughout (HomeScreen, LatestValuesCard, AiScreen input bar, AiScreen disclaimer, WeeklyReport? no—WeeklyReport uses all(16)).
- `AlignmentDirectional.centerStart` / `AlignmentDirectional.bottomStart` (HealthGauge badge) — respects RTL.
- `WrapAlignment.center`, `CrossAxisAlignment.start` (start-aligned in RTL).
- `Icons.chevron_left` in ReportsTab is the one exception (directionally ambiguous in RTL).

---

## 10. SUMMARY TABLE

| Screen | File | Purpose | Main components | Known issues |
|--------|------|---------|-----------------|--------------|
| Welcome | `features/auth/welcome_screen.dart` | Signed-out landing: sign up / login / social | AppScaffold, Image.asset logo, AppButton ×2, SocialSignInRow | Fixed 120×120 logo |
| SignUp | `features/auth/sign_up_screen.dart` | Account creation (email XOR phone + password) | AppScaffold, IdentifierModeSwitch, AppTextField, PasswordField, FriendlyError, AppButton | None |
| Login | `features/auth/login_screen.dart` | Sign-in (email XOR phone + password) | AppScaffold, IdentifierModeSwitch, AppTextField, PasswordField, FriendlyError, AppButton, SocialSignInRow | None |
| Otp | `features/auth/otp_screen.dart` | 6-digit code + 60s resend cooldown | AppScaffold, EmptyState, AppTextField, FriendlyError, AppButton ×3 | None |
| ChangePassword | `features/profile/change_password_screen.dart` | Change password (current/new/confirm) | AppScaffold, FriendlyError ×2, AppCard, AppTextField ×3, AppButton ×2 | None |
| Onboarding | `features/onboarding/onboarding_screen.dart` | One-time profile setup, skippable steps | AppScaffold, AppProgressBar, AppTextField, chips, AppButton | None |
| Home | `features/home/home_screen.dart` | Dashboard: gauges + record entry | AppScaffold, StatusPill, FriendlyError, LatestValuesCard, AppButton ×2 | Redundant spacing (3× SizedBox.sm) |
| LatestValuesCard | `features/home/latest_values_card.dart` | Gauge tiles + details sheet | HealthGauge (3-per-row Wrap), AppButton | None |
| SyncStatusCard | `features/home/sync_status_card.dart` | Sync status + progress + actions | AppCard, StatusPill, AppProgressBar, AppButton ×2 | None |
| Insights | `features/insights/insights_screen.dart` | Metric trend chart over 7/30/90 days | AppScaffold, AppCard, _Picker, chart, _Row, _Baseline, _NoData | None |
| AI | `features/ai/ai_screen.dart` | Status-gated chat | AppScaffold, _Loading, EmptyState, _Chat (bubbles + input + send), _Disclaimer | None |
| ReportsTab | `features/reports/presentation/reports_tab.dart` | List weekly report, open on tap | AppScaffold, ListView, ListTile (chevron_left icon) | White area above bottom bar; chevron_left directionally ambiguous |
| WeeklyReport | `features/reports/presentation/weekly_report_screen.dart` | Weekly report data + limitations + metric cards | Scaffold (bare), AppBar, _ErrorView (FilledButton), _ReportView, _MetricCard, _ReasonCard | Bare Scaffold (not AppScaffold), hard-coded padding, FilledButton not AppButton, textDirection rtl hard-coded |
| Profile | `features/profile/profile_screen.dart` | Profile fields + edit / password / devices / sync / logout | AppScaffold, ThemeToggleButton, AppCard, _row ×8, AppButton ×4, SyncStatusCard, AlertDialog | Long values ellipsised silently |
| ProfileEdit | `features/profile/profile_edit_screen.dart` | Edit name/age/gender/height/weight | AppScaffold, AppTextField ×4, chips, FriendlyError, AppButton ×2 | None |
| ConnectedDevices | `features/profile/connected_devices_screen.dart` | Phone health store + smart watch brands | AppScaffold, AppCard ×(1+n), StatusPill, AppButton ×3, AlertDialog | Watch row brand text clipped / chip overlap; yellow-black overflow stripe |
| RecordsList | `features/records/records_list_screen.dart` | Offline paged record list | AppScaffold, ListView, _DayGroup, AppCard, StatusPill | Reject reason textAlign.end |
| ManualEntry | `features/records/manual_entry_screen.dart` | Hand-enter one record | AppScaffold, AppTextField ×6, _DateTimeRow, _ImplausibleHint, AppButton | Date text compressed by inline buttons |
| Gallery (debug) | `features/dev_gallery/gallery_screen.dart` | Component gallery (debug only) | AppScaffold, IconButton, GallerySections | Debug-only |
| ServerCheck (debug) | `features/dev_server_check/server_check_screen.dart` | GET /health + /ready (debug only) | AppScaffold, AppButton, _ProbeCard ×2, FriendlyError | Debug-only |
| ProfileLoadError | `app/router.dart` | Profile load failed, retry | AppScaffold, FriendlyError | None |
| RouteNotFound | `app/router.dart` | No route matches | AppScaffold, EmptyState, AppButton | None |

| ServerCheck (debug) | `features/dev_server_check/server_check_screen.dart` | GET /health + /ready (debug only) | AppScaffold, AppButton, _ProbeCard ×2, FriendlyError | Debug-only |
| ProfileLoadError | `app/router.dart` | Profile load failed, retry | AppScaffold, FriendlyError | None |
| RouteNotFound | `app/router.dart` | No route matches | AppScaffold, EmptyState, AppButton | None |


**Hard-coded L/R (none found in features/design_system/app):**
- No `EdgeInsets.only(left:/right:)`, no `Alignment.centerLeft`/`Alignment.centerRight`, no `TextAlign.left`/`TextAlign.right` found in the searched directories. The app consistently uses directional-aware properties.

**Redundant but harmless RTL:**
- `weekly_report_screen.dart` hard-codes `textDirection: TextDirection.rtl` on many `Text` widgets (already covered by app-wide Directionality).
- `records_list_screen.dart` reject reason uses `textAlign: TextAlign.end`.

**Contrast / color:** Error uses coral (`#F87171`) not harsh red; color is never the only signal (StatusPill pairs icon + word; chips pair check icon + color; mode switch pairs fill + border + check icon).

- `records_list_screen.dart`: reject-reason `Text` uses `textAlign: TextAlign.end` (hard-coded end alignment; redundant in RTL but not incorrect).
- No `EdgeInsets.only(left/right)` or `Alignment.centerLeft/Right` or `TextAlign.left/right` were found in features/design_system/app — the app consistently uses `start`/`end`/`centerStart`/`Center`/`AlignmentDirectional`. So no hard-coded L/R alignment issues were found.

### 8.6 Other observed issues
- `mobile\lib\features\home\home_screen.dart`: three consecutive `SizedBox(height: AppSpacing.sm)` (lines 72-74) — redundant spacing.
- `mobile\lib\features\reports\presentation\weekly_report_screen.dart`: uses bare `Scaffold` instead of `AppScaffold` (inconsistent app bar / safe-area / page padding), hard-coded `EdgeInsets.all(16)` and `SizedBox(height: 16/24)`, and `FilledButton` instead of `AppButton` in `_ErrorView` (design-token inconsistency).
- `mobile\lib\features\auth\welcome_screen.dart`: logo uses fixed `120×120` size (hard-coded, not responsive).
- `mobile\lib\features\records\manual_entry_screen.dart`: `_DateTimeRow` places two `TextButton`s inline after an `Expanded` date Text, which can compress the date text on narrow screens.

Fields used: `metricType`, `range`, daily points (date/value), `trend.change`, `coverage` (`observed`, `expected`), `baseline` (`sufficient`, `mean`, `unit`).

**AiChatState / AiGate** (`mobile\lib\features\ai\ai_controller.dart`)
Used by: AiScreen.
Fields used: `gate` (loading/unavailable/ready), messages (role/text), `sending`, `error`.

**ServerCheckState / ProbeResult** (`mobile\lib\features\dev_server_check\server_check_controller.dart`)
Used by: ServerCheckScreen.
Fields used: `running`, `health` (`ok`, `summary`, `latency`, `requestId`), `ready`.

**RecordsProviders / records owner** — offline record storage.

- `insightsBarLegend`, `insightsEmptyBody`, `insightsEmptyTitle`, `insightsMore`.
- `recordsErrorBadRange`.
- `sleepDurationLabel`, `sleepEndLabel`, `sleepStartLabel`.
- `statusAi`.
- `syncDevice`, `syncDevicePill`, `syncDeviceStatus*`, `syncDownloading`, `syncLastSync`, `syncNoDevice`, `syncPending`, `syncSyncErrorBody`, `syncSyncNow`, `syncSyncStep*`, `syncUpload*`.
- `timeAgoHours`, `timeAgoMinutes`, `timeJustNow`.

**Caveat:** A few "unused" keys may be accessed via an abbreviated local variable (e.g. `sl.` in `LatestValuesCard` for `gaugeViewTrend`/`gaugeCheckValue`/`gaugeRecheckHint`) which the text search did not capture; those should be re-verified manually.

**Farsi text:** All values are in Farsi (Persian/Arabic script), e.g. `navHome = "خانه"`, `authLoginButton = "ورود"`, `profileTitle = "پروفایل"`, `weeklyReportTitle = "گزارش هفتگی"`. Numbers are rendered with Persian digits via `PersianNumbers.toPersian`/`PersianNumbers.digits`.

- HealthGauge ring: diameter 84, stroke 6
- FriendlyError info icon: 24
- EmptyState icon: 40 (in 88×88 circle)

### 5.7 Minimum tap targets

- `AppSizes.minTapTarget = 56` (from rules.md)
- `AppSizes.buttonMinHeight = 64`
- ThemeToggleButton: 56×56 square
- IdentifierModeSwitch segments: 56 px min height
- `_chip` (gender/unit/mode): `minHeight: 56`
- `NavigationBar` height: 72

### 5.8 Motion (`AppMotion`)

- standard: 240 ms ease-out
- reduced: 120 ms (when OS disableAnimations)
- `durationOf(context)` returns reduced if `MediaQuery.disableAnimations`

### 5.9 Light vs dark differences

Same token structure, different hex values. Light uses `#FFFFFF` background, `#0F172A` text, `#3B82F6` primary (deeper blue than dark's `#60A5FA`). `ColorScheme` light uses `onPrimary: #FFFFFF`, `onSecondary: #FFFFFF`, etc. Dark uses `onPrimary: tokens.background`. Both share `error: #F87171`, `warning: #FBBF24`/`#F59E0B`, `berry: #A855F7`. `scrim` identical (`#CC05080F`).

### 5.10 Font files

Declared in pubspec.yaml `flutter > fonts`:
- `assets/fonts/Vazirmatn-Regular.ttf` (weight 400)
- `assets/fonts/Vazirmatn-Medium.ttf` (weight 500)
- `assets/fonts/Vazirmatn-Bold.ttf` (weight 700)

Only Vazirmatn is bundled; no fallback family declared.

### 4.10 ThemeToggleButton — `mobile\lib\features\profile\theme_toggle_button.dart`
**Constructor:** `ThemeToggleButton({Key? key})` (no parameters)
**Look & feel:** `Semantics(toggled: isDarkMode, label: themeToggleTooltip) > IconButton(icon: dark_mode_outlined / light_mode_outlined, tooltip: themeToggleTooltip, color: tokens.primary, minimumSize: 56×56 square, borderRadius: button=16)`. OnPressed → `themeControllerProvider.notifier.toggleTheme()`.
**Usages:** ProfileScreen (appBar actions, top-left in RTL).

**Constructor:** `EmptyState({required IconData icon, required String title, required String message, Widget? action})`
**Look & feel:** `Center > SingleChildScrollView(padding: horizontal pageHorizontal, vertical xl) > Column(min)`: `Container(88×88, circle, surface) + Icon(40, textSubtle)`, spacer lg, title (`h3`, center, text), spacer sm, message (`small`, center, textSubtle), optional action (spacer xl + widget).
**Usages:** Otp (not-ready), Profile (empty), AI (unavailable), RecordsList (empty).

**Usages:** Welcome (sign up, login), SignUp (continue, login text), Login (login, sign up text), Otp (verify, resend, sign up), ChangePassword (cancel, save), Home (add new, view all), Profile (edit, change password, logout), ProfileEdit (cancel, save), ConnectedDevices (connect, import, disconnect), ServerCheck (run), Onboarding (continue/submit).

### 4.3 AppCard — `app_card.dart`
**Constructor:** `AppCard({required Widget child, EdgeInsetsGeometry padding = all(lg=16), VoidCallback? onTap, VoidCallback? onLongPress, Color? color, Color? borderColor, EdgeInsetsGeometry? margin})`
**Look & feel:** `DecoratedBox` with `color: tokens.surface`, `borderRadius: Radius.circular(20 = card)`, `Border.all(tokens.outline, width: 1 = borderWidth)`. `InkWell` with same radius. No drop shadow (elevation via lighter surface + hairline). Padding default `lg`.
**Usages:** Profile (profile card, connected devices card), ProfileEdit (form card), Insights (chart card), RecordsList (record cards), ServerCheck (_ProbeCard), ChangePassword (form card), Onboarding (step cards), SyncStatusCard (on Home), ConnectedDevices (phone card, watch card, brand rows).

**User actions:** Tap retry → reload profile.
**States:** Error with retry.

#### 3.9.4 _RouteNotFoundScreen — in `mobile\lib\app\router.dart`
**Purpose:** Shown when no route matches.
**Layout:** `AppScaffold` with `EmptyState` (explore_off icon, routeNotFoundTitle, routeNotFoundBody, AppButton backToHome → `/home`).
**User actions:** Tap back to home → `/home`.
**Text keys:** `routeNotFoundTitle`, `routeNotFoundBody`, `backToHome`.

**User actions:** Tap connect → confirm dialog (`connectedSheetTitle`, intro body, read-only note, local note; secondary/cancel + confirm) → `connect()`. Tap import now → `importNow()`. Tap disconnect → `disconnect()`.
**States:** Connecting/importing/disconnecting (button spinners), errors (`_errorText` coral), import result (success text), partial permission (`connectedErrPermissionPartial`).
**Text keys:** `connectedDevicesTitle`, `connectedPhoneTitle`, `connectedPlatformAndroid`, `connectedPlatformIos`, `connectedPhoneOrigin`, `connectedPhoneRecords`, `connectedStatusConnected/NotConnected/NeedsPermission/Unavailable`, `connectedAlreadyConnected`, `connectedConnect`, `connectedConnectSemantic`, `connectedImportNow`, `connectedImportNowSemantic`, `connectedImportDone`, `connectedImportNone`, `connectedWatchTitle`, `connectedWatchIntro`, `connectedCapSupported/DependsOnWatchApp/NotPossible/Unverified`, `connectedWatchOrigin`, `connectedWatchLastImport`, `connectedDisconnectAction`, `connectedSheetTitle`, `connectedIntroBody`, `connectedIntroReadOnly`, `connectedSheetLocalNote`, `buttonSecondary`, `connectedSheetConfirm`, `connectedErrNotInstalled`, `connectedErrPermissionDenied`, `connectedErrPermissionPartial`, `connectedErrSignedOut`, `connectedErrImportFailed`, `connectedErrUnknown`.
**Known visual problems:** Watch row: `Row` contains `Icon` + `SizedBox` + `Expanded(Text)` + `StatusPill`. The `Expanded` Text with `maxLines` unset can overflow when brand + status pill are long; no `overflow`/`softWrap` handling on the brand Text. This is the smart watch card where the "Apple" title can be clipped and a chip overlaps text.

#### 3.6.2 WeeklyReportScreen — `mobile\lib\features\reports\presentation\weekly_report_screen.dart`
**Purpose:** The weekly report, loaded once and re-loaded on retry. Shows period, record count, metric count, limitations, per-metric cards, disclaimer.
**Layout:** `Scaffold` (NOT `AppScaffold`) with `AppBar(title: weeklyReportTitle)`. Body: `report.when` → loading (`Center` + `CircularProgressIndicator`), error (`_ErrorView`: Center > Padding(24) > Column: title, body, retry `FilledButton` 56px), data (`_ReportView`: ListView padding=16, children: period/record/metric count Texts with `textDirection: rtl`, limitation Texts, `_ReasonCard` or `_MetricCard`s, disclaimer Text).
**User actions:** Tap retry → `ref.invalidate(weeklyReportProvider)`.
**States:** Loading (center spinner), error (`_ErrorView` with retry), empty reason (`_ReasonCard`), data (per-metric cards).
**Text keys:** `weeklyReportTitle`, `weeklyReportErrorTitle`, `weeklyReportErrorBody`, `weeklyReportErrorRetry`, `weeklyReportPeriod`, `weeklyReportRecordCount`, `weeklyReportMetricCount`, `weeklyReportCoveragePartial`, `weeklyReportInformational`, `weeklyReportNoRecordsTitle`, `weeklyReportNoRecordsBody`, `weeklyReportNoMetricBlocksTitle`, `weeklyReportNoMetricBlocksBody`, `weeklyReportDisclaimer`, `metricHeartRate`, `metricBloodPressure`, `metricGlucose`, `metricSpo2`, `metricTemperature`, `metricWeight`, `metricSteps`, `metricSleep`, `metricUnknown`.
**Known visual problems:** Uses bare `Scaffold` instead of `AppScaffold` (inconsistent with the rest of the app; no safe-area/page padding convention, no consistent app bar style). Hard-coded `EdgeInsets.all(16)` and `SizedBox(height: 16/24)`. `textDirection: TextDirection.rtl` hard-coded on many `Text` widgets (redundant given the app-wide Directionality, but not incorrect). `_ErrorView` uses `FilledButton` (Material default, not `AppButton`) — design-token inconsistency.

**User actions:** Tap metric tile → opens details sheet, then `onMetricTap` → `/insights`. Tap add new → `/home/records/new`. Tap view all → `/home/records`. Tap retry on error → refresh.
**States:** Offline (StatusPill), error (FriendlyError with retry), summary (caption), empty gauges (empty text).
**Text keys:** `homeTitle`, `dashOffline`, `errorTitle`, `errorBody`, `errorRetry`, `dashSummary7`, `recordsAddNew`, `recordsViewAll`.
**Known visual problems:** Three consecutive `SizedBox(height: AppSpacing.sm)` (lines 72-74) — redundant spacing.

**User actions:** Type 3 passwords. Local mismatch check. Tap submit → server call; on success pop. Tap cancel → pop.
**States:** Loading (save button spinner), error (FriendlyError), mismatch (inline FriendlyError).
**Text keys:** `authChangePasswordTitle`, `errorTitle`, `authErrorWrongCurrent`, `authErrorPasswordMismatch`, `authCurrentPassword`, `authNewPassword`, `authConfirmPassword`, `authCancel`, `authChangePasswordButton`.
**Known visual problems:** None notable.

**User actions:** Tap sign up → `/auth/signup`. Tap login → `/auth/login`. Tap social buttons (Google/Apple) via `SocialSignInRow`.
**States:** No loading/empty/error states (static landing).
**Text keys:** `authWelcomeTitle`, `authWelcomeBody`, `authSignUpButton`, `authLoginButton`, plus `AppConfig.appName` (not localized).
**Known visual problems:** Logo uses fixed 120×120 size (hard-coded).

|---|---|---|---|---|---|
| 1 (rightmost) | 0 | `/home` | `navHome` | `Icons.home_outlined` | `Icons.home` |
| 2 | 1 | `/insights` | `navInsights` | `Icons.insights_outlined` | `Icons.insights` |
| 3 | 2 | `/ai` | `navAi` | `Icons.auto_awesome_outlined` | `Icons.auto_awesome` |
| 4 | 4 | `/reports` | `navReports` | `Icons.article_outlined` | `Icons.article` |
| 5 (leftmost) | 3 | `/profile` | `navProfile` | `Icons.person_outline` | `Icons.person` |

**Branch-index mismatch:** In `destinations`, the 4th entry has `index: 4` (reports) but appears before the 5th entry which has `index: 3` (profile). The labels are resolved by `index` via `labelFor` (`switch (index) { 3 => navProfile, 4 => navReports }`), so the *labels* line up correctly with their branch indices. However, the visual RTL order places **reports at position 4** (with branch index 4) and **profile at position 5** (with branch index 3), so the list is not sorted by branch index. This is the noted mismatch between list order and branch index.

`NavigationBar` height: 72 (above the 56 px minimum tap target). `selectedIndex` is computed by `destinations.indexWhere((d) => d.index == currentIndex)`. `onDestinationSelected(position)` calls `onDestinationSelected(destinations[position].index)`.

- `flutter_markdown_plus: ^1.0.12` — markdown rendering
- `health: ^13.3.2` — OS health bridge (read-only)
- `cupertino_icons: ^1.0.8`

**Entry point** (`mobile\lib\main.dart`):
```dart
import 'package:test_p1/app/app.dart' as app;
void main() => app.main();
```
`app.dart` locks the app to Farsi/RTL via `Directionality(textDirection: TextDirection.rtl, ...)`, sets `locale: AppConfig.locale` (`fa_IR`), supports only that locale, and builds light/dark themes from `buildAppTheme`.

**Font** — Vazirmatn only (Regular 400, Medium 500, Bold 700) from `assets/fonts/`. Branding assets from `assets/branding/`.
