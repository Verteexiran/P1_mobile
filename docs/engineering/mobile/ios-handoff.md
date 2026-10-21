# iOS handoff — building Test-P1 on a Mac

Windows can produce Android release builds, but **iOS builds require macOS
with Xcode** (Apple's toolchain has no Windows port). This document is the
complete path from a blank Mac to a signed `.ipa`, plus the two Apple-specific
constraints (developer-account tier and the Sign in with Apple seam) that a
Windows-only engineer cannot resolve from this side.

## What F10 already prepared (nothing to redo on the Mac)

- **Bundle id** is `com.testp1.test_p1` everywhere (`Runner.xcodeproj`,
  `Info.plist`, Dart `package:test_p1`). Do not change it: the frozen backend
  contract and any future App Store record key off this id.
- **Display name** is `Test-P1` (`CFBundleDisplayName` in
  `ios/Runner/Info.plist`) — this is what the user sees under the icon.
- **App icon** and **launch screen** assets were regenerated from
  `mobile/assets/branding/` (`logo-1024.png`, `logo-foreground.png`,
  `logo-white.png`) with `flutter_launcher_icons` and `flutter_native_splash`.
  The `AppIcon.appiconset` and `LaunchScreen.storyboard` are committed; no
  Xcode asset-catalog work is needed.
- **Podfile** is the stock Flutter template; CocoaPods dependencies come from
  `flutter pub get` + `pod install` below.

## 1. Install Xcode

1. Install **Xcode** from the Mac App Store (the current stable release; it
   is ~12 GB download, ~30+ GB after unpacking — check free disk space
   before starting).
2. Open Xcode once and accept the licence:
   ```bash
   sudo xcodebuild -license accept
   ```
3. Install the Xcode command-line tools it prompts for, or explicitly:
   ```bash
   xcode-select --install
   ```

## 2. Install Flutter and verify the toolchain

1. Install Flutter (the project pins **Flutter 3.47.6 / Dart 3.13.5**; use
   `flutter version 3.47.6` or `fvm use 3.47.6` if you manage versions with
   [fvm](https://fvm.app/)).
2. Run the doctor and confirm the iOS chain is green:
   ```bash
   flutter doctor
   flutter doctor -v   # full paths, for debugging a red item
   ```
   You want **no red crosses** on: Flutter, Android toolchain (optional on a
   Mac, but useful for parity), Xcode, and Chrome (optional).

## 3. Clone and fetch Dart packages

```bash
git clone <this-repo-url>
cd Test-P1/mobile
flutter pub get
```

`pubspec.lock` is committed, so `pub get` reproduces the exact dependency
tree. Do not run `pub upgrade` unless a task says to.

## 4. Install CocoaPods dependencies

`flutter pub get` normally runs `pod install` for you on first iOS build. To
run it explicitly (or after editing the Podfile):

```bash
cd ios
pod install --repo-update
cd ..
```

Always open the generated **`Runner.xcworkspace`**, never `Runner.xcodeproj`
— the workspace contains the Pods project that `pod install` produces, and
opening the bare `.xcodeproj` gives undefined-symbol errors at link time.

## 5. Configure signing in Xcode

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Select the **Runner** project in the navigator → **Runner** target →
   **Signing & Capabilities** tab.
3. Under **Signing**, choose **Automatically manage signing**.
4. Pick your **Team** from the dropdown. If none is listed, add your Apple
   ID first (Xcode → Settings → Accounts) and, for a paid account, register
   the team under the developer portal.
5. Confirm the **Bundle Identifier** is `com.testp1.test_p1` (it already is
   in the committed project; this step is a sanity check after any local
   merge).
6. Set a unique **Display Name** only if you fork the app for a different
   product — the committed value is `Test-P1`.

## 6. Run on a device or simulator

```bash
flutter devices          # list connected iPhones / simulators
flutter run -d <device-id>
```

The first build compiles the Dart AOT snapshot and links the native shell;
subsequent hot-reload runs are fast. Confirm the dark Farsi shell appears
(RTL, five bottom tabs: خانه، بینش‌ها، هوش مصنوعی، گزارش‌ها، پروفایل) and
that the welcome screen shows the Test-P1 logo above the app name.

To talk to a backend that is not on `localhost`, inject the API base URL
(see `lib/core/network/api_config.dart`):

```bash
flutter run -d <device-id> --dart-define=API_BASE_URL=https://<backend-host>/api/v1
```

The default `http://127.0.0.1:8000/api/v1` only works when the backend runs
on the same machine and the simulator's loopback reaches it (true for the
iOS Simulator; for a physical iPhone, use the Mac's LAN IP or a tunnel).

## 7. Build a release `.ipa`

```bash
flutter build ipa --release \
  --dart-define=API_BASE_URL=https://<backend-host>/api/v1
```

The output is `build/ios/ipa/*.ipa` plus a `.xcarchive`. The `.ipa` is
signed with the team selected in step 5 and is ready for TestFlight or
App Store distribution via Transporter / `xcrun altool` /
`xcrun notarytool`.

## Apple Developer account: free vs paid

| | **Free (personal team)** | **Paid (99 USD/year, org)** |
|---|---|---|
| Debug to your own device | ✅ | ✅ |
| TestFlight / App Store distribution | ❌ | ✅ |
| App Store public listing | ❌ | ✅ |
| Push Notifications (APNs) | ❌ (capability unavailable) | ✅ |
| **Sign in with Apple** | ❌ (requires paid account + paid capability) | ✅ |
| Code signing certificate expiry | 7 days — re-sign frequently | 1 year (auto-renewed by Xcode) |

A free personal team is fine for day-to-day development on your own iPhone.
Any store build, TestFlight build, or Sign in with Apple integration
**requires the paid membership** — this cannot be worked around from code.

## Sign in with Apple — iOS-specific prerequisite

The app already has a working social-auth seam
(`lib/features/auth/social_auth_provider.dart`): the Apple button is real
code wired to `POST /auth/social` on the frozen backend, but the token
acquisition is a `NotConfiguredSocialAuthProvider` stub that answers
"unavailable" (a calm Farsi note, never a crash). Replacing the stub with
the real `sign_in_with_apple` SDK is gated on the following, all of which
happen in Xcode on a **paid** account:

1. Xcode → Runner target → **Signing & Capabilities** → **+ Capability** →
   **Sign in with Apple** (adds the entitlement to
   `Runner.entitlements`).
2. Apple Developer portal → Identifiers → `com.testp1.test_p1` → enable the
   **Sign in with Apple** service, and configure the Services ID + key that
   the **backend** will use to verify the identity token (the server does
   the verification per ADR-0008 — the app only transports the token).
3. Add the `sign_in_with_apple` Flutter package and implement
   `SocialAuthProvider.acquireIdToken()` for
   `SocialProviderKind.apple`, returning `SocialAuthIdToken(idToken)`.

Steps 1–2 are Apple-console work that a Windows engineer cannot perform;
step 3 is a normal Dart task once the entitlement exists. Until the SDK
task lands, the stub is the correct production behaviour (button visible,
tap → quiet "unavailable" note), so **nothing in this handoff is blocked on
Apple sign-in**.

## M1 — HealthKit capability and connected-devices verification (MacBook)

The Android Health Connect path is verified on Windows; the iOS HealthKit path
needs a Mac. The friend with the MacBook should do the following before any iOS
release build:

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Select the **Runner** target → **Signing & Capabilities** → **+ Capability** →
   **HealthKit**. This adds the `com.apple.developer.healthkit` entitlement to
   `Runner.entitlements`. Without it, `hasPermissions`/`requestAuthorization`
   fail at runtime.
3. Open `ios/Runner/Info.plist` and confirm
   `NSHealthShareUsageDescription` is present and in Farsi (it is committed as
   `NSHealthShareUsageDescription` = the Farsi rationale). Do not leave the
   stock English placeholder; App Store review rejects a missing/mismatched
   HealthKit usage string.
4. Build and run on a **real, paired iPhone** — Apple Watch data only exists on
   a real device. The iOS Simulator has no HealthKit data of its own and cannot
   exercise brand detection.

What to verify on the real iPhone:

- **Connect**: Profile → Connected devices → Connect grants HealthKit read
  permission and the phone card shows Connected.
- **Permissions**: granted types match the list in "Before publishing" below;
  partial grant shows the needs-permission state, not a crash.
- **Import**: Import now completes and reports a count (or the "nothing new"
  sentence when empty).
- **Sync**: imported records reach the backend through the existing sync
  pipeline without duplicate `client_record_id`.
- **Brand detection**: Apple Watch samples resolve to `WatchBrand.apple`
  (manufacturer "Apple", model starting with "Watch"); Xiaomi samples written
  by Mi Fitness/Zepp into Apple Health resolve to `WatchBrand.xiaomi` via the
  origin rules. Record any mismatch.

What `/dev/health-bridge` shows (debug build only): platform, HealthKit SDK
status, granted data types, origin label, last import time, record count, and
per-sample origin/device fields with the resolved watch brand. Use it to fix
the origin/device rule lists in `watch_brand_rules.dart` if real devices differ.

If something fails, send back: Xcode console log (no health values expected),
the `/dev/health-bridge` screenshot, device model and iOS version, watch model
and watchOS version, and which step failed.

## Before publishing

Google Play:
- Health Connect permissions declaration (Play Console → App content → Health
  Connect permissions): declare every READ permission in
  `android/app/src/main/AndroidManifest.xml` and justify each.
- Privacy policy URL covering health data collection, use, sharing, retention,
  and deletion.

App Store:
- HealthKit usage descriptions (`NSHealthShareUsageDescription`) in `Info.plist`.
- Privacy nutrition labels / answers for the data types below.

Data types the app reads (one line each):
- Heart rate — resting and active heart rate series for trends and reports.
- Steps — daily step counts for activity trends.
- Sleep — sleep sessions and stages for sleep insights.
- SpO2 — blood oxygen readings for trend tracking.
- Weight — body weight entries for weight trend.
- Body temperature — temperature readings for trend tracking.
- Blood pressure — systolic/diastolic readings for trend tracking.
- Blood glucose — glucose readings for trend tracking.
- (iOS only) Apple Health source metadata — used only to detect the watch brand
  of an imported sample; never shown as a health value.


## Troubleshooting

- **`xcode-select: error` / licence errors** — run
  `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` and
  `sudo xcodebuild -license accept`.
- **CocoaPods "repo update" timeouts** — retry with `--repo-update` once,
  or `pod repo update` standalone; mirrors are configured in the Podfile if
  you are behind a firewall.
- **Signing error on a free team** — the 7-day certificate may have expired;
  open Xcode, re-select the team, and rebuild.
- **`flutter build ipa` fails with a provisioning error** — the bundle id
  `com.testp1.test_p1` must be registered under your team (automatic
  signing does this on the first archive); for a free team, ensure the id is
  not already claimed by another personal team.
- **Simulator cannot reach the backend** — use the Mac's LAN IP in
  `API_BASE_URL`, not `127.0.0.1`, when testing on a physical device.

