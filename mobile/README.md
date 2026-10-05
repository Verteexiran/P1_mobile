# test_p1 (mobile)

Flutter client for Test-P1 (Android + iOS). Package `test_p1`, org `com.testp1`.
Backend contract is frozen: see `docs/api/mobile-contract.md` and
`docs/engineering/backend-full-description.txt`. Mobile rules:
`docs/engineering/mobile/rules.md`.

## Prerequisites

- Flutter 3.47.6 (stable), Dart 3.13.5
- Android SDK 36.0.0 + build-tools 36.0.0, licenses accepted
- Android phone with USB debugging enabled, connected via USB

## How to run on a phone

```powershell
cd mobile
flutter devices
flutter run -d R5CX52MAB4V
```

If the device id differs, use the id shown by `flutter devices`.
Confirm the default demo counter app appears on the phone.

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

