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

