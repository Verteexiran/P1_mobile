# F10 report — branding, release signing, builds, iOS handoff

Branding (launcher icons, splash, display name, welcome-screen logo), Android
release signing + verified release builds (APK + AAB), an iOS handoff
document for the macOS-only build path, and `--dart-define=API_BASE_URL`
documentation. Environment: Windows 11, Flutter 3.47.6 / Dart 3.13.5,
JDK 21 (`C:\Program Files\Java\jdk-21`), Android SDK/build-tools 36.0.0.

## What was built

### Branding pipeline (`flutter_launcher_icons` + `flutter_native_splash`)

- Added `flutter_launcher_icons: ^0.14.0` and `flutter_native_splash: ^2.3.0`
  (dev) to `mobile/pubspec.yaml`, with generator configs driven by the three
  committed logos in `mobile/assets/branding/`:
  - `logo-1024.png` (1024×1024 RGB) → Android legacy icons + iOS AppIcon.
  - `logo-foreground.png` (RGBA) → Android adaptive-icon foreground.
  - `logo-white.png` (RGBA) — spare light-mode asset, committed for future use.
- Android: adaptive icon (bg `#0B1220`, fg `logo-foreground` with 16% inset),
  legacy `mipmap-*` icons, and an Android 12+ splash (`values-v31`,
  `values-night-v31`) that does **not** clobber the adaptive icon. iOS:
  full `AppIcon.appiconset` regenerated, `remove_alpha_ios` +
  `background_color_ios: "#0B1220"` for a matching dark launch screen.
- **Declared `assets/branding/` under `flutter: assets:`** — the generators
  read the PNGs off disk, but only a declared asset is bundled into the app;
  without this the welcome-screen `Image.asset` could not load the logo at
  runtime (and failed widget tests with a codec error).

### Display name and identifiers

- Android `AndroidManifest.xml` `android:label` → `Test-P1`.
- iOS `Info.plist` `CFBundleDisplayName` → `Test-P1`.
- iOS bundle id `com.testp1.testP1` → `com.testp1.test_p1` in
  `Runner.xcodeproj/project.pbxproj` (matches the Dart
  `namespace`/`applicationId`). Verified via `aapt dump badging`.

### Welcome-screen logo

- `lib/features/auth/welcome_screen.dart`: added
  `Image.asset('assets/branding/logo-foreground.png', width: 120, height: 120)`
  above the app-name text. 120 px (not 180 px) keeps the Google/Apple social
  row inside the default 800×600 widget-test viewport so
  `auth_screens_test.dart` can still tap the Google button without scrolling.

### Android release signing

- `android/app/build.gradle.kts`: added a `release` signing config that loads
  `rootProject.file("key.properties")` (throws `GradleException` if missing,
  so a release build fails fast instead of producing an unsigned artifact);
  `storeFile` resolves via `rootProject.file(...)` so the path is relative to
  `android/`, not `android/app/`. Release buildType uses the config.
- `android/key.properties` (gitignored) holds `storeFile`/`storePassword`/
  `keyAlias`/`keyPassword`; `android/keystore/testp1-upload-key.keystore`
  (2048-bit RSA, alias `testp1`) generated with the bundled JDK 21 `keytool`.
  `.gitignore` already covers `key.properties`, `*.jks`, `*.keystore`.


### Release builds and API base URL

- `flutter build apk --release` → `app-release.apk` (60.6 MB) and
  `flutter build appbundle --release` → `app-release.aab` (58.4 MB), both
  signed with the release keystore.
- Manifest check: `INTERNET` present, `application-label: Test-P1`, no
  `usesCleartextTraffic`/network-security override (cleartext blocked by
  default). Branding assets confirmed inside the APK
  (`assets/flutter_assets/assets/branding/*.png`).
- `mobile/README.md` documents the signing flow, keystore generation, and
  `--dart-define=API_BASE_URL=https://<host>/api/v1` (the frozen v1 backend
  origin; default `http://127.0.0.1:8000/api/v1` for `adb reverse`).

### iOS handoff

- `docs/engineering/mobile/ios-handoff.md`: Xcode install → `flutter doctor`
  → clone → `pub get` → `pod install` → `Runner.xcworkspace` (never
  `.xcodeproj`) → signing Team/bundle id → run → `flutter build ipa`; plus
  the free-vs-paid Apple account table and the Sign in with Apple capability
  (the app already ships a wired `SocialAuthProvider` seam whose Apple token
  acquisition is a stub until the paid-account entitlement exists).

## Files created (F10)

- `mobile/assets/branding/` — `logo-1024.png`, `logo-foreground.png`,
  `logo-white.png` (brand source art; prerequisite, now committed).
- `mobile/android/key.properties` — signing credentials template, filled with
  real values (gitignored, never committed).
- `mobile/android/keystore/testp1-upload-key.keystore` — 2048-bit RSA upload
  key (gitignored, never committed).
- `docs/engineering/mobile/ios-handoff.md` — macOS build handoff.
- `docs/engineering/mobile/task-f10-report.md` — this report.
- Generated (by `flutter_launcher_icons` / `flutter_native_splash`, committed):
  Android `mipmap-*` + `mipmap-anydpi-v26` icons, `values-v31` /
  `values-night-v31` splash, `values/colors.xml`, splash
  `drawable*` backgrounds; iOS `AppIcon.appiconset` (incl. new 50/57 px
  sizes), `LaunchImage.imageset`, `LaunchScreen.storyboard`.

## Files changed (F10)

- `mobile/pubspec.yaml` — generator deps + configs; **`assets:` declaration
  for `assets/branding/`**.
- `mobile/pubspec.lock` — refreshed by `flutter pub get`.
- `mobile/android/app/build.gradle.kts` — release signing config.
- `mobile/android/app/src/main/AndroidManifest.xml` — label `Test-P1`.
- `mobile/android/app/src/main/res/values{,-night}/styles.xml` — splash.
- `mobile/ios/Runner/Info.plist` — `CFBundleDisplayName` `Test-P1`.
- `mobile/ios/Runner.xcodeproj/project.pbxproj` — bundle id
  `com.testp1.test_p1`.
- `mobile/lib/features/auth/welcome_screen.dart` — logo `Image.asset`.
- `mobile/README.md` — release signing + `API_BASE_URL` sections.

## Commands run (all inside `mobile/` unless noted)

- `flutter pub get` — exit 0.
- `dart run flutter_launcher_icons` — Android + iOS icons generated.
- `dart run flutter_native_splash:create` — splash assets generated (did not
  clobber the adaptive icon).
- PowerShell edits: `AndroidManifest.xml` label, `Info.plist`
  `CFBundleDisplayName`, `project.pbxproj` bundle id (all verified).
- `keytool -genkeypair ...` (JDK 21) — keystore created; values written to
  `android/key.properties`.
- `flutter build apk --release` — **Built `app-release.apk` (60.6 MB)**, exit 0.
- `flutter build appbundle --release` — **Built `app-release.aab` (58.4 MB)**,
  exit 0.
- `aapt dump badging app-release.apk` — `package: com.testp1.test_p1`,
  `uses-permission: INTERNET`, `application-label: Test-P1`.
- `aapt2 dump xmltree AndroidManifest.xml` — no `usesCleartextTraffic`.
- `aapt list app-release.apk` — all three `assets/branding/*.png` bundled.
- `flutter analyze` — 11 infos, all pre-existing (`sync_dtos.dart`,
  `insights_trend_chart.dart`), **0 in F10 files**.
- `dart format --set-exit-if-changed lib/features/auth/welcome_screen.dart`
  — `Formatted 1 file (0 changed)`.
- `flutter test` — **226 pass, 2 fail** (both pre-existing, see below).

## Test results

- Full suite: **226 pass, 2 fail**. The 2 failures are **pre-existing and
  unrelated to F10** — both reproduce on the committed `master` tree with all
  F10 changes stashed:
  - `test/app_test.dart: every tab shows a localized placeholder screen` —
    `pumpAndSettle timed out` (an F09-era tab-schedule issue; verified by
    `git stash`-ing the F10 files and re-running: same failure).
  - `test/records_local_test.dart: schema (v1) creates the records table and
    the three owner indexes` — the known F08 index-count drift (expects 3
    indexes, DB has 4 with `idx_records_owner_server`).
- F10-specific verification:
  - The welcome-screen logo initially failed widget tests with
    `Unable to load asset: assets/branding/logo-foreground.png` because
    `assets/branding/` was not declared under `flutter: assets:`. Declaring
    it fixed the codec errors and is required for the real app to show the
    logo.
  - At 180 px the logo pushed the Google button off-screen
    (`Offset(593, 628)` vs `Size(800, 600)`), failing
    `auth_screens_test.dart: tapping Google shows the calm not-configured
    notice`. Shrinking the logo to 120 px brought the social row back into
    the viewport; that test now passes.

## Problems / warnings

- **Disk full (ENOSPC) during an earlier build attempt** — the C: volume had
  ~0 bytes free; `mobile/build/` and `mobile/android/.gradle/` were deleted
  to free space (the build regenerated them). Watch free space: the release
  build + Gradle cache grew the tree back to a few GB.
- `run_commands` sometimes returns empty/partial stdout (Gradle writes to
  stderr and PowerShell wraps `NativeCommandError`); success was inferred
  from exit codes and artifact existence rather than trusting the log text.
- The release build logs benign warnings: JDK 21 "restricted method" notices
  from the Gradle 9.3.1 native-platform jar, and the Flutter-IO.cn asset
  mirror message — both cosmetic, no action needed.
- `key.properties` and the keystore contain the real passwords for this test
  project; they are gitignored. For a production key, generate new secrets
  and store them in a password manager, not in the repo.

## Final gate

| Check | Result |
| ----- | ------ |
| `flutter pub get` | exit 0 |
| `flutter build apk --release` | **`app-release.apk` 60.6 MB, signed** |
| `flutter build appbundle --release` | **`app-release.aab` 58.4 MB, signed** |
| APK badging | `com.testp1.test_p1`, label `Test-P1`, `INTERNET` present, no cleartext |
| APK assets | `assets/branding/*.png` bundled |
| `flutter analyze` | 11 infos, all pre-existing, 0 in F10 files |
| `dart format` (F10 Dart) | 0 changed |
| `flutter test` | 226 pass / 2 fail (both pre-existing, F08 + F09) |
| iOS handoff | `docs/engineering/mobile/ios-handoff.md` written |

## Follow-ups (out of scope for F10)

- iOS `.ipa` build + signing must happen on macOS per `ios-handoff.md`
  (cannot be done from this Windows machine).
- Sign in with Apple: implement the real
  `sign_in_with_apple` provider behind `appleSocialAuthProviderProvider` once
  a paid Apple Developer account adds the entitlement.
- The 2 pre-existing test failures (F09 `pumpAndSettle`, F08 schema index)
  belong to those tasks' follow-up, not F10.

