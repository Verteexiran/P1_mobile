# test_p1 (mobile)

Flutter client for Test-P1 (Android + iOS). Package `test_p1`, org `com.testp1`.
Backend contract is frozen: see `docs/api/mobile-contract.md` and
`docs/engineering/backend-full-description.txt`. Mobile rules:
`docs/engineering/mobile/rules.md`.

## Prerequisites

- Flutter 3.47.6 (stable), Dart 3.13.5
- Android SDK 36.0.0 + build-tools 36.0.0, licenses accepted
- Android phone with USB debugging enabled, connected via USB

## App shape

- Farsi only, locale `fa_IR`, always right-to-left. Every UI string lives in
  `lib/l10n/app_fa.arb`; run `flutter gen-l10n` after editing it.
- The app name is the single constant `AppConfig.appName` in
  `lib/app/constants.dart`.
- Dark theme only. Tokens are in `lib/design_system/tokens.dart`.
- Vazirmatn (400/500/700) is bundled in `assets/fonts/`, no downloading.
- Numbers are shown with Persian digits and Jalali dates with
  `shamsi_date`; storage and the API stay Latin/ISO-8601 UTC.

## Debug gallery

In a debug build, open `/dev/gallery` to see every component in every
state:

```powershell
cd mobile
flutter run -d R5CX52MAB4V --route /dev/gallery
```

The route is only registered when `kDebugMode` is true, so it does not
exist in a release build.

## How to run on a phone

```powershell
cd mobile
flutter devices
flutter run -d R5CX52MAB4V
```

If the device id differs, use the id shown by `flutter devices`.
Confirm the dark Farsi shell appears with the five bottom tabs
(خانه، بینش‌ها، هوش مصنوعی، گزارش‌ها، پروفایل).

## How to run tests

```powershell
cd mobile
flutter test
```

## How to build

```powershell
cd mobile
flutter build apk --debug
```

Release notes: `flutter build apk --release`, `flutter build appbundle`.
iOS builds require macOS with Xcode: `flutter build ipa` (not available on Windows).

### Android release signing

Release builds are signed with a keystore that is **never committed**. The
credentials live in `mobile/android/key.properties` (gitignored, together
with `*.jks` / `*.keystore`). `android/app/build.gradle.kts` reads this file
and throws a `GradleException` if it is missing, so a release build fails
fast on a machine that has no signing key instead of silently producing an
unsigned or debug-signed artifact.

Generate a one-time upload key (JDK 21 is the version used here):

```powershell
& "C:\Program Files\Java\jdk-21\bin\keytool.exe" -genkeypair -v `
  -keystore android\keystore\testp1-upload-key.keystore `
  -alias testp1 -keyalg RSA -keysize 2048 -validity 10000 `
  -storepass <store-password> -keypass <key-password> `
  -dname "CN=Test P1, OU=Test, O=Test, L=City, ST=State, C=IR"
```

Then fill in `android/key.properties` (paths are relative to `android/`):

```properties
storeFile=keystore/testp1-upload-key.keystore
storePassword=<store-password>
keyAlias=testp1
keyPassword=<key-password>
```

With the key in place, a signed release builds normally:

```powershell
flutter build apk --release        # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release  # build/app/outputs/bundle/release/app-release.aab (Play Store)
```

Back up the keystore and its passwords in a password manager: losing them
blocks future updates to an already-published app (the signing key cannot be
recovered, only reset via Play's key-rotation flow).

### Pointing the app at a backend (API_BASE_URL)

The base URL of the frozen v1 backend is injected at build time via
`--dart-define=API_BASE_URL=...` (see `lib/core/network/api_config.dart`).
The default is `http://127.0.0.1:8000/api/v1`, which works for a phone over
USB with `adb reverse tcp:8000 tcp:8000`. For a release that talks to a
deployed backend, pass the real origin explicitly:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

Do not hard-code a host in the source; each environment (local, staging,
production) supplies its own URL at build time. The value must be an
`https://` origin in production (Android blocks cleartext HTTP by default
from API 28, and iOS App Transport Security blocks plain HTTP on iOS).

