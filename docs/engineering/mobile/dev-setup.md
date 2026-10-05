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
  constraints are pinned — no `any`) and the Aliyun mirror
  (`https://maven.aliyun.com/repository/public/`) in
  `mobile/android/build.gradle.kts` (and `mobile/android/settings.gradle.kts`)
  should help dependencies resolve without the canonical hosts. The machine
  also already points Flutter/pub at its mirrors via
  `PUB_HOSTED_URL=https://pub.flutter-io.cn` and
  `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`.
- **If a normal `flutter pub get` times out**, run:

  ```powershell
  flutter pub get --no-precompile
  ```

- **Gradle (machine-local, outside the repo):** the Flutter SDK's own included
  build `C:\src\flutter\packages\flutter_tools\gradle\settings.gradle.kts` must
  list the same Aliyun mirrors (`public`, `google`, `central`), otherwise
  `:gradle:compileKotlin` fails because `dl.google.com` returns 404 here.
  Re-apply that edit after every Flutter upgrade. A transient
  `502 Bad Gateway` from the mirror is normal — Flutter's automatic build
  retry usually recovers, or just re-run the command.

Verified by F00-HOTFIX: `flutter pub get`, `flutter build apk --debug`, and
`flutter run -d R5CX52MAB4V` (app opens on the SM A256E) all succeed with these
fallbacks in place.
