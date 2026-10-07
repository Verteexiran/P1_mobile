# F03: Authentication flow

| | |
|---|---|
| **Version** | 1.0 |
| **Context** | Mobile (Flutter) — sign-up, verify, login, logout, session gate |
| **Backend** | F02 HTTP client + token refresh already in place |
| **Status** | Implemented, tests green, gate: closed |

## What was built

### Request / response DTOs (`lib/core/network/auth_dtos.dart`)

Hand-written DTOs that follow the frozen contract exactly. Every `fromJson`
reads the known keys and ignores the rest, so additive backend changes can
never break parsing (rules §4). No code generation.

- `AuthIdentifier` — one half of the XOR rule (`email` **or** `phone`)
- `AuthUserDto`, `VerificationChallengeDto`, `SignupResponseDto`,
  `SessionResponseDto`, `OkResponseDto`

### Repository layer

- `AuthRepository` (abstract) — the frozen operations: `signUp`, `verify`,
  `resendCode`, `login`, `socialLogin`, `logout`, `changePassword`.
- `ApiAuthRepository` — builds the exact request bodies from the contract and
  parses the frozen error envelope into `AppFailure`.
- `authRepositoryProvider` — the app's backend.

### State, session and routing

- `SessionStatus` + `SessionController` (Riverpod `Notifier`) — restores the
  session at startup, saves tokens after a `SessionResponse`, tears down on
  sign-out. A failed refresh arrives through `SignOutBus` (F02).
- `sessionControllerProvider` + a `ref.listen` in `routerProvider` that moves
  the user the instant a sign-in/sign-out lands.
- `GoRouter` now declares the **auth routes at top level** (`/auth/welcome`,
  `/auth/signup`, `/auth/verify`, `/auth/login`) and a **session gate** in
  `redirect`: signed-out users only see auth screens; signed-in users land on
  the Home tab; the app reopens signed in using stored tokens.

### Screens (Farsi, RTL, dark)

- `WelcomeScreen` — "Create account / Sign in / Google & Apple".
- `SignUpScreen` — email **or** phone (+ mode switch), password.
- `OtpScreen` — 6-digit code, visible 60 s countdown, resend button disabled
  during cooldown, back/navigation to sign-up.
- `LoginScreen` — email **or** phone + password.
- `auth_form_widgets.dart` — `IdentifierModeSwitch`, `PasswordField`
  (reveal toggle), `SocialSignInRow` (buttons + calm "not configured" notice).

### Social auth seam

- `SocialAuthProvider` interface + `NotConfiguredSocialAuthProvider` that
  answers `SocialAuthUnavailable` (calm Farsi note, never an error).
- Google and Apple buttons are visible and wired through the interface; real
  SDKs + Apple iOS developer setup arrive in a later task.

### Validation

- `auth_validators.dart` — pure client-side validators against the contract:
  email `^[^@\s]+@[^@\s]+\.[^@\s]+$` ≤320, phone `^\+?[1-9]\d{6,14}$` ≤32,
  password 8–128, code exactly 6 digits.
- Persian digits are normalized to Latin before matching, so Farsi-key input
  still validates.
- Errors are Farsi sentences (ARB), inline, never block typing, and clear on
  edit. 409/429/wrong-OTP have their own wording.

### Failure mapping

- `auth_failure.dart` maps endpoint + code → category → Farsi sentence:
  - verify 401 → wrong code
  - login 401 → invalid credentials
  - signup 409 → "already registered"
  - resend 409 → "already verified", 404 → "no pending account"
  - 429 → "retry after N seconds" (Persian digits)
  - social 409 → "sign in with password"
  - not-configured → calm info line

### Design-system touch-ups (F01/F02 leftovers)

- `app_text_field.dart` — adds `obscureText` + `suffix` (password reveal).
- `app_scaffold.dart` — adds `leading` (explicit back button).
- `core/utils/persian_numbers.dart` — `toLatin()` for Farsi-key digit input.

## Validation rules (from docs/api/auth.md)

| Field | Rule |
|---|---|
| Email | `^[^@\s]+@[^@\s]+\.[^@\s]+$`, max 320 chars |
| Phone | `^\+?[1-9]\d{6,14}$`, max 32 chars |
| Password | 8–128 chars |
| Code | exactly 6 digits |

## Tests (all `flutter test`)

| File | Coverage |
|---|---|
| `mobile/test/fake_auth_repository.dart` | Scriptable `ApiResult`s + call recorder + fixtures |
| `mobile/test/auth_controller_test.dart` | signup/verify/login success, wrong OTP, **cooldown**, 409, 429, social not-configured, logout |
| `mobile/test/auth_repository_test.dart` | exact paths/bodies, `fromJson` tolerance |
| `mobile/test/router_redirect_test.dart` | signed out, signed in, refresh failure |
| `mobile/test/auth_validation_test.dart` | email/phone/password/code, Persian-digit input |
| `mobile/test/auth_screens_test.dart` | Farsi/RTL, OTP countdown ticks to zero, social notice |

## Commands

```powershell
cd c:\Users\Salar_vljd\Desktop\1\Test-P1\mobile
flutter format --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --debug
```

## Known limitations

- Social sign-in is not-configured (UI only; real SDKs later; Apple needs
  the Mac developer setup).
- `changePassword` is repository-only (screen arrives F04).
- The app treats `restoring` as "gate closed" so protected content never
  shows before tokens are confirmed.

## Decisions

- Session `restoring` is gate-closed (no flash of a protected route).
- Refresh stays in F02's `ApiClient`; the session controller only signs out
  on `SignOutBus`.
- The router's `redirect` reads the session status on every navigation, so
  the gate opens the moment `SessionController` settles.
- Auth routes live inside the router, not in `AppShell`, so the gate is
  explicit and testable.
