# F00 report — Flutter project and rules

## Files created
- `mobile/` — untouched `flutter create --org com.testp1 --project-name test_p1 --platforms=android,ios` demo project (no packages added, no app features).
- `mobile/README.md` — replaced template README: run on phone, run tests, build.
- `mobile/android/settings.gradle.kts` — mirror entries only (Aliyun Google/Central/Gradle-plugin + `storage.flutter-io.cn/download.flutter.io` for `io.flutter:*` engine artifacts), with comments marking them removable where Google Maven is reachable. No version or plugin changes.
- `docs/engineering/mobile/rules.md` — EXACT rules from the F00 spec.
- `docs/engineering/mobile/task-f00-report.md` — this file.

## Files changed
- `.gitignore` — kept all backend ignores; added Flutter/Dart section (`.dart_tool/`, `.flutter-plugins`, `.flutter-plugins-dependencies`, `.pub-cache/`, `.pub/`, `build/`) and required entries (`mobile/build/`, `key.properties`, `*.jks`, `*.keystore`, `local.properties`, `*.apk`, `*.aab`, `*.ipa`, `Pods/`, `mobile/ios/Pods/`).
- `README.md` — layout now shows `mobile/` (lib/android/ios/test) instead of empty `android/` + `ios/` placeholders.

## Files deleted
- `android/` and `ios/` root placeholders (both verified empty via `cmd /c dir /a` = 0 files before removal).

## Packages added
- None (demo `cupertino_icons` + `flutter_lints` from template only).

## Commands run (repo root `c:\Users\Salar_vljd\Desktop\1\Test-P1`, PowerShell, one per line)
1. `git --version` → `git version 2.49.0.windows.1` — PASS.
2. `flutter --version` → `Flutter 3.47.6 stable, Framework 5fc346839b (2026-09-30), Dart 3.13.5` — PASS.
3. `flutter doctor -v` → Flutter/Android toolchain (SDK 36.0.0, licenses accepted)/Chrome/Connected device/Network all green; only Visual Studio missing (ignored per task) — PASS.
4. `adb devices` → bare `adb` not on PATH (NOT a toolchain failure); full path `"...\sdk\platform-tools\adb.exe" devices -l` → `R5CX52MAB4V device product:a25xdxx model:SM_A256E` — PASS.
5. `flutter devices` → `SM A256E R5CX52MAB4V android-arm64 Android 16 (API 36)` + Windows/Chrome/Edge — PASS.
6. `flutter create --org com.testp1 --project-name test_p1 --platforms=android,ios mobile` → `Wrote 75 files` — PASS.
7. Gates inside `mobile/`:
   - `dart format --set-exit-if-changed .` → `Formatted 2 files (0 changed)` — PASS.
   - `flutter analyze` → `No issues found!` — PASS.
   - `flutter test` → `All tests passed!` (Counter increments smoke test) — PASS.
   - `flutter build apk --debug` → `Built build\app\outputs\flutter-apk\app-debug.apk` (150 MB, 272.9 s) — PASS.

## Test results
- `flutter test`: 1/1 passed (untouched demo widget test).
- `flutter analyze`: no issues. `dart format`: clean.

## Problems
1. `flutter build apk --debug` first failed: `Plugin com.android.application:9.1.0 not found` — `dl.google.com`/`maven.google.com` return 404 from this network (regional filter; note env already uses `storage.flutter-io.cn` Flutter mirror + `pub.flutter-io.cn`). Fixed with mirror repos in `mobile/android/settings.gradle.kts` (Aliyun Google mirror, verified to serve AGP 9.1.0) + a `~/.gradle/init.d` hook for the Flutter SDK's own `:gradle` included build — no repo files touched by the hook.
2. Build then stalled on AGP's `sdkmanager` auto-install: SDK had only `platforms;android-37.0`, app targets API 36; local cmdline-tools is a bootstrapper that 404s downloading the new Android CLI. Fixed by manually installing `platforms;android-36` (platform-36_r02.zip from Tencent mirror, SHA1 `2c1a80dd...` verified) and NDK `28.2.13676358` (android-ndk-r28c-windows.zip, SHA1 `086bba43...` verified). One handmade `package.xml` for android-36 used an invalid schema and was replaced with a clone of android-37.0's valid one.
3. Build then failed on `io.flutter:flutter_embedding_debug` (published to Google Maven only, absent from Aliyun). Fixed with `https://storage.flutter-io.cn/download.flutter.io/` repo (same mirror family Flutter already uses here).
4. Init-script hook removed at the end (it clashed with the loader's `FAIL_ON_PROJECT_REPOS`); all mirror config now lives in `mobile/android/settings.gradle.kts` only.

## Warnings
- Gradle prints Java 25 native-access warnings (`net.rubygrapefruit...` / `--enable-native-access`) — cosmetic, build succeeds.
- `Warning: SDK processing... only understands SDK XML versions up to 3 but ... version 4` — cosmetic version skew between AGP and new cmdline-tools; harmless.
- `flutter doctor` Visual Studio missing — ignored per F00 (mobile-only task).
- `mobile/android/local.properties` contains local SDK paths; ignored by git (Flutter-generated `android/.gitignore`).

## Decisions
- Mirrors added to settings rather than downgrading AGP/Kotlin/Gradle versions: template versions (AGP 9.1.0, KGP 2.4.0, Gradle 9.3.1) are current and valid; the failure was purely network reachability. Comments in settings mark mirrors removable where Google Maven works.
- `dependencyResolutionManagement.repositoriesMode = PREFER_SETTINGS` added so `:app` deps also resolve via mirrors.
- F00 scope respected: no packages, no features, nothing in `backend/`.
- `flutter run` on the phone NOT executed (long builds + needs user to watch device); user to confirm demo app via `flutter run -d R5CX52MAB4V` using `mobile/README.md`.

## Git
- Commit 1: `Backend frozen baseline` (backend + docs + root files, without mobile/rules).
- Commit 2: `F00: Flutter project and rules` (mobile/ + rules.md + report + README/.gitignore updates).
- Build output (`mobile/build/`, `.dart_tool/`, `local.properties`) verified git-ignored, not committed.
