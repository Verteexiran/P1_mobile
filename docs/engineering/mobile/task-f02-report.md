# F02 report — API client, token storage, error handling, server check

Tested `dio` client for the frozen v1 backend: secure token storage, sealed
`AppFailure` handling, one-shot 401 refresh with a single-refresh lock,
hand-written DTOs, and a debug-only server-check screen.

## Files created

### Network core (`mobile/lib/core/network/`)
- `api_config.dart` — `ApiConfig.baseUrl` from `--dart-define=API_BASE_URL`
  (default `http://127.0.0.1:8000/api/v1`, matching `adb reverse tcp:8000
  tcp:8000`), plus the `X-Request-ID` and `Retry-After` header names.
- `token_store.dart` — `TokenStore` interface over
  `flutter_secure_storage` (access + refresh), with `InMemoryTokenStore` for
  tests. Tokens are never logged (rules §8).
- `dtos.dart` — hand-written DTOs (`HealthDto`, `ReadyDto`, `TokenPairDto`)
  with `fromJson`/`toJson`. Unknown JSON keys are ignored, never round-tripped
  (rules §4).
- `api_client.dart` — the single safe entry point. Sealed
  `ApiResult<T>` = `ApiOk<T>` (data + last `X-Request-ID`) or `ApiErr<T>`
  (`AppFailure`). Attaches the bearer, parses the frozen error envelope into
  `AppFailure` (via `AppFailure.fromCode`), honors `Retry-After` on 429, and
  maps transport errors to `NetworkFailure`. `_AuthInterceptor` skips
  `/health`, `/ready` and the refresh call itself (`f02_no_auth` extra); a 401
  triggers exactly one `POST /auth/refresh` shared by parallel waiters
  (`_refreshFuture` lock), the rotated pair is saved before any waiter
  replays, and the replay is marked `f02_retried` so it can never loop.
  Refresh failure clears the session and calls `_onSignedOut`.
- `sign_out_bus.dart` — broadcast stream so screens can react to a forced
  sign-out from anywhere.
- `providers.dart` — Riverpod providers wiring `TokenStore`, `ApiClient` and
  the sign-out bus (3.x `Notifier`/`NotifierProvider` style, no
  StateNotifier).

### Debug server check (`mobile/lib/features/dev_server_check/`)
- `server_check_controller.dart` — `ServerCheckController`
  (`Notifier<ServerCheckState>`) runs `GET /health` and `GET /ready`, records
  status, latency and request id per probe, never throws.
- `server_check_screen.dart` — debug-only screen (Farsi, from the ARB) that
  shows both probes, latency, request ids and a retry button. RTL,
  56 px targets, status never signalled by colour alone.

### Tests (`mobile/test/`)
- `api_client_test.dart` — 10 tests (listed under Test results).
- `fake_adapter.dart` — `FakeAdapter` (a scripted Dio `HttpClientAdapter`),
  `FakeReply`, `RecordedCall` with `.bearer` and
  `FakeAdapter.count(method, path)` so tests can assert the refresh ran
  exactly once.

## Files changed

- `mobile/lib/core/errors/app_failure.dart` — grew from one generic class to
  a sealed family: `ValidationFailure` (field errors kept, detail messages
  dropped), `UnauthorizedFailure`, `ForbiddenFailure`, `NotFoundFailure`,
  `ConflictFailure`, `RateLimitedFailure` (with `retryAfterSeconds`),
  `ServerFailure`, `NetworkFailure`, `UnknownFailure`, plus
  `AppFailure.fromCode(...)` used at call sites. Existing `message(l10n)`
  behaviour is unchanged: every code maps to Farsi, unknown codes collapse to
  `unknown`, raw backend text is never stored or shown (rules §5).
- `mobile/lib/app/constants.dart` — `AppRoutes.devServerCheck`
  (`/dev/server-check`).
- `mobile/lib/app/router.dart` — server-check route registered inside the
  same `includeDevRoutes` gate as the gallery (never in release).
- `mobile/lib/l10n/app_fa.arb` — 12 new `serverCheck*` strings (Farsi only).
- `mobile/lib/l10n/gen/app_localizations.dart`,
  `..._fa.dart` — regenerated with `flutter gen-l10n`.
- `mobile/pubspec.yaml` / `pubspec.lock` — added `dio: ^5.11.1` and
  `flutter_secure_storage: ^11.2.0`.
- `mobile/test/core_test.dart` — migrated to the sealed API
  (`AppFailure.fromCode`, `isA<UnknownFailure>`, `ValidationFailure`).
- `mobile/android/app/src/main/AndroidManifest.xml` — added
  `uses-permission INTERNET` to the main manifest (F00 shipped it only in
  the debug manifest, so a release build would have had no network).
- `mobile/android/settings.gradle.kts`, `mobile/android/build.gradle.kts` —
  F02 network fix: the Aliyun Maven mirrors stopped answering from this
  network, rotated to Tencent's aggregate mirror
  (`https://mirrors.cloud.tencent.com/nexus/repository/maven-public/`);
  `google()`/`mavenCentral()`/`gradlePluginPortal()` kept as fallbacks.
- `mobile/android/gradle.properties` — F02 network fix: raised
  `org.gradle.internal.repository.max.retries=6`, set
  `initial.backoff=500`, `http.connectionTimeout=10000`,
  `http.socketTimeout=60000` so the flaky VPN can be survived by retries.
- `docs/engineering/mobile/dev-setup.md` — documents the mirror rotation, the
  hand-installed SDK packages, and `--dart-define=API_BASE_URL` usage.
- Machine-local, outside the repo: `C:\src\flutter\packages\flutter_tools\
  gradle\settings.gradle.kts` — same Aliyun → Tencent rotation (F00-HOTFIX
  precedent; required by every build because the Flutter Gradle included
  build resolves its own dependencies).

## Packages added

- `dio: ^5.11.1` — HTTP client (named by the task).
- `flutter_secure_storage: ^11.2.0` — token storage (named by the task).

Nothing else (rules §10). Transitive arrivals: `path_provider` (via
flutter_secure_storage) and its Android implementation `jni`/`path_provider_
android` — no build_runner, no freezed, no code generation beyond
`flutter gen-l10n` (regenerating the checked-in localizations, which F01
already used).

## Commands run (all inside `mobile/`, PowerShell)

### Gates (rules.md §12)

```text
> dart format --set-exit-if-changed .
Formatted 42 files (0 changed) in 0.20 seconds.

> flutter analyze
No issues found! (ran in 3.2s)

> flutter test
00:05 +52: All tests passed!

> flutter build apk --debug
√ Built build\app\outputs\flutter-apk\app-debug.apk
```

All four gates were run again after the last edit (this report included) and
are green.

### Other

```text
> flutter gen-l10n          # after the app_fa.arb additions
> git status --short        # scope check before the commit
```

Environment repair commands run for gate 4 (machine-level, documented in
`dev-setup.md`): mirror probes with `curl -I` against
`mirrors.cloud.tencent.com` / `maven.aliyun.com` / `repo1.maven.org`, then

```text
# platform 35 (jni pins compileSdk = 35; sdkmanager cannot bootstrap here)
curl -L -o %TEMP%\platform-35_r01.zip https://mirrors.cloud.tencent.com/AndroidSDK/platform-35_r01.zip
Expand-Archive ... → %TEMP%\p35\android-35 → <sdk>\platforms\android-35\

# CMake for :jni's native build ([CXX1300])
curl -L -o %TEMP%\cmake-3.22.1-windows.zip https://mirrors.cloud.tencent.com/AndroidSDK/cmake-3.22.1-windows.zip
Expand-Archive ... → <sdk>\cmake\3.22.1\   (zip has no wrapper folder)
```

## Test results

`flutter test`: **52/52 pass** — the 42 F01 tests plus these 10 new ones:

1. `ApiClient success → parses health, tracks request id, sends no auth header`
2. `ApiClient success → parses ready`
3. `ApiClient success → public probes send no bearer even when signed in`
4. `ApiClient refresh → 401 refreshes once, saves rotated tokens, retries`
5. `ApiClient refresh → refresh failure clears the session and emits signed out`
6. `ApiClient parallel refresh → parallel 401s share exactly one refresh`
7. `ApiClient error mapping → each envelope code maps to the right failure`
8. `ApiClient error mapping → 429 respects Retry-After`
9. `ApiClient error mapping → no network response maps to a network failure`
10. `DTOs → ignore unknown JSON keys`

Notable assertions: refresh runs exactly once (`adapter.count('POST',
'/auth/refresh') == 1`) for both the single and the parallel case, the
rotated pair is persisted before replay (`new-access`/`new-refresh`), the
refresh body carries the old refresh token, public probes never send a
bearer, and every envelope code maps to its sealed failure subtype with
`request_id` preserved.

## Problems hit and fixed

1. **`api_client_test.dart` was corrupted by a large editor write** (the
   editor tool fails past ~6000 chars). Repaired by rewriting the file in
   structured chunks instead of one replacement; all later edits on it were
   small and anchored.
2. **Parallel-refresh test was timing-dependent** — it tried to distinguish
   the initial 401 from the replay by bearer presence, but `/health` is a
   public probe and carries no bearer. Now keyed on call count (first five
   calls 401, later ones 200), which is deterministic.
3. **Five `const FakeReply(...)` compile errors** after switching replies to
   hold non-const JSON maps — `const` removed where the literal is dynamic.
4. **`INTERNET` permission was debug-only.** `flutter build apk --debug` in
   F00 worked because of the debug manifest, but release builds would silently
   have no network. Added `uses-permission INTERNET` to the main manifest.
5. **Generated localizations were stale** after the ARB additions —
   `flutter gen-l10n` re-run; `app_localizations*.dart` regenerated and
   checked in (F01 precedent).
6. **Gate 4 failed three times, all environment (not app code), each fixed:**
   - `Failed to find Platform SDK with path: platforms;android-35` — the F02
     dependency chain `flutter_secure_storage → path_provider_android → jni`
     pins `compileSdk = 35` and this machine only had platforms 36/37;
     `sdkmanager` cannot bootstrap because `dl.google.com` 404s here. Fixed by
     installing `platform-35_r01.zip` (64,281,654 bytes, verified) from the
     Tencent Android SDK mirror into `<sdk>\platforms\android-35\`.
   - `Could not resolve com.google.crypto.tink:tink-android:1.23.0` (12-minute
     stall then `BUILD FAILED`) — the F00 Aliyun Maven mirrors were
     connect-timing-out from this network. Verified `maven.aliyun.com` dead,
     `repo1.maven.org`, `plugins.gradle.org` and Tencent's
     `maven-public` alive (the latter serving Google-Maven-only artifacts such
     as `androidx` too), then rotated the mirrors in
     `settings.gradle.kts` (both repository blocks), `build.gradle.kts` and
     the machine-local Flutter SDK `settings.gradle.kts`, and added the Gradle
     retry/timeout system properties to `gradle.properties`.
   - `[CXX1300] CMake '3.22.1' was not found in SDK, PATH, or by cmake.dir
     property` — the `:jni` native build needs the SDK's CMake package and
     there was no `<sdk>\cmake` at all. Fixed by installing
     `cmake-3.22.1-windows.zip` (16,116,742 bytes, verified, contains
     `bin\cmake.exe` and `bin\ninja.exe`) into `<sdk>\cmake\3.22.1\`.
   After these three installs/rotations, `flutter build apk --debug` passed
   twice (full build and incremental re-verification). No F02 source code was
   changed to make gate 4 pass.

## Warnings

- Gradle prints Java native-access warnings (`net.rubygrapefruit...`,
  `--enable-native-access`) — cosmetic, same as F00/F01, build succeeds.
- `Warning: SDK processing. This version only understands SDK XML versions up
  to 3 but an SDK XML file of version 4 was encountered` — the AGP-bundled
  parser is older than metadata written by newer SDK tools; benign, the build
  continues and passes.
- This network still flaps (connects are blackholed for seconds at a time).
  Gradle now retries (see `gradle.properties`), but a build on a bad day can
  still be slow. Documented in `dev-setup.md`; mirrors may need rotating
  again in the future.

## Decisions

1. **Sealed `ApiResult<T>` instead of thrown exceptions.** Callers must
   pattern-match `ApiOk`/`ApiErr`, so a failure can never be silently
   swallowed and no raw backend text can reach the UI (rules §5). Dio
   exceptions stay inside `ApiClient`.
2. **`AppFailure` became a sealed family with `fromCode`.** Keeps F01's
   contract (code → Farsi message, unknown → `unknown`) while letting F02
   carry structured extras (`fieldErrors`, `retryAfterSeconds`) without ever
   storing English detail messages. `core_test.dart` was migrated, not
   weakened.
3. **One refresh for many waiters.** The first 401 stores its future in
   `_refreshFuture`; every parallel 401 awaits the same future instead of
   starting its own refresh (the test asserts one `POST /auth/refresh` for
   five parallel 401s). Rotated tokens are written to the store *before* the
   waiters are released, so replayed requests use the new access token and
   the next refresh cannot reuse a dead refresh token.
4. **Refresh-loop guard is an explicit Dio extra** (`f02_retried`), not a
   URL string check, and `/health`, `/ready` plus the refresh request are
   excluded from bearer attachment by `f02_no_auth`. Public probes must never
   leak a token.
5. **Hand-written DTOs, no code generation** (rules §10). Three DTOs are less
   code than a generator dependency, unknown keys are ignored by design
   (rules §4), and `toJson()` round-trips only known fields.
6. **`API_BASE_URL` via `--dart-define`, defaulting to `127.0.0.1`.** No
   secrets and no hostnames in source; the default matches the USB
   `adb reverse` workflow used on this machine.
7. **`INTERNET` in the main manifest.** Debug-only permission looked fine
   until a release build; F02 ships the real one.
8. **Environment fixes were chosen to keep the repo honest.** Missing SDK
   packages were installed on the machine (not worked around in code); repo
   gradle changes are limited to the mirror rotation and download-retry
   tuning, each commented with its reason and mirrored in `dev-setup.md`.
   This supersedes F01 decision 9 ("gradle not touched"), which held only
   while the F00 mirrors worked.
9. **Server check is a screen + Riverpod controller, no repository layer.**
   It is a debug probe for the frozen `/health` and `/ready` endpoints, sits
   behind `includeDevRoutes`, and feature repositories arrive with the tasks
   that need them (rules §3 applies to real features).

## Scope

F02 only: transport, token storage, failure mapping and the debug
verification screen. No auth/health feature UI, no repositories or local
database, no sync, nothing in `backend/`, next task not started. Stopping
here.

## Git

- Commit: `F02: api client, token refresh, server check` — the network core,
  sealed failures, server-check screen, tests, localization, environment
  fixes (manifest, mirrors, Gradle retries) and this report.
- Build output (`mobile/build/`, `.dart_tool/`, `local.properties`) stays
  git-ignored.