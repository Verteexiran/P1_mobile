# Mobile dev setup

## Network setup for Iran

The network this project is developed on reaches the internet through
**Psiphon** (or a similar VPN). While the VPN is active, the canonical hosts
(`pub.dev`, `dl.google.com`, `repo.maven.apache.org`) are often unreachable,
answer with `404`, or time out. The project carries these fallbacks:

- **Use Psiphon or a similar VPN** (or an equivalent tunnel) before running
  any Flutter/Gradle command, and keep the phone unlocked with USB debugging
  enabled for `flutter run`.
- **If `pub.dev` fails** (e.g. `Insufficient permissions to the resource at
  https://pub.dev`), the pinned versions in `mobile/pubspec.yaml` (all
  constraints are pinned — no `any`) and the Tencent mirror
  (`https://mirrors.cloud.tencent.com/nexus/repository/maven-public/`) in
  `mobile/android/build.gradle.kts` (and `mobile/android/settings.gradle.kts`)
  should help dependencies resolve without the canonical hosts. The machine
  also already points Flutter/pub at its mirrors via
  `PUB_HOSTED_URL=https://pub.flutter-io.cn` and
  `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`.
  F02 rotated these mirrors: the earlier Aliyun URLs stopped answering from
  this network (TCP connect timeouts), and the connection still flaps — so
  `mobile/android/gradle.properties` also raises Gradle's download retries
  (`org.gradle.internal.repository.max.retries=6`) and shortens the connect
  timeout so transient drops recover on retry.
- **If a normal `flutter pub get` times out**, run:

  ```powershell
  flutter pub get --no-precompile
  ```

- **Gradle (machine-local, outside the repo):** the Flutter SDK's own included
  build `C:\src\flutter\packages\flutter_tools\gradle\settings.gradle.kts` must
  list the same Tencent mirror (`maven-public`), otherwise
  `:gradle:compileKotlin` fails because `dl.google.com` returns 404 here.
  Re-apply that edit after every Flutter upgrade. A transient
  `502 Bad Gateway` from the mirror is normal — Flutter's automatic build
  retry usually recovers, or just re-run the command.

Verified by F00-HOTFIX: `flutter pub get`, `flutter build apk --debug`, and
`flutter run -d R5CX52MAB4V` (app opens on the SM A256E) all succeed with these
fallbacks in place. Re-verified by F02: gate 4 is green again after the mirror
rotation and the manual SDK package installs below.

## Android SDK packages (installed by hand)

`sdkmanager` cannot bootstrap on this network (`dl.google.com` 404), so
missing SDK packages are installed manually from the Tencent Android SDK
mirror (`https://mirrors.cloud.tencent.com/AndroidSDK/`):

- `platform-35_r01.zip` → unzip into `<sdk>\platforms\android-35\`. Needed
  because the `flutter_secure_storage → path_provider_android → jni` chain
  pins `compileSdk = 35` (otherwise the build fails with
  `Failed to find Platform SDK with path: platforms;android-35`).
- `cmake-3.22.1-windows.zip` → unzip into `<sdk>\cmake\3.22.1\` (the zip has
  no wrapper folder). Needed by `:jni`'s native build (otherwise
  `[CXX1300] CMake '3.22.1' was not found in SDK, PATH, or by cmake.dir`).

## Backend base URL (F02)

The API client reads `API_BASE_URL` from `--dart-define`; the default
`http://127.0.0.1:8000/api/v1` matches a phone connected over USB with
`adb reverse tcp:8000 tcp:8000`:

```powershell
flutter run
# Backend on another host (e.g. phone on Wi-Fi):
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/v1
```

The debug-only server-check screen (`/dev/server-check`) shows live `/health`
and `/ready` results.
