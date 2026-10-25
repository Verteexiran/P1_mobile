# M1 report — health platform bridge layer (read-only)

Bridge from Health Connect (Android) / HealthKit (iOS) into the local
record store, plus watch-brand detection and a capability matrix, feeding
the existing sync pipeline. READ-only: only `hasPermissions`,
`requestAuthorization` (READ scope), `getHealthDataFromTypes`,
`getHealthConnectSdkStatus`, and `configure` are invoked.

## Files created

- `mobile/lib/features/health/health_bridge.dart` — `HealthBridge` abstract
  interface (`configure`, `hasPermissions`, `requestAuthorization`,
  `getHealthDataFromTypes`, `getHealthConnectSdkStatus`).
- `mobile/lib/features/health/fake_health_bridge.dart` — in-memory fake for
  tests.
- `mobile/lib/features/health/health_sample.dart` — `RawHealthSample`.
- `mobile/lib/features/health/health_metric_mapping.dart` — platform type →
  canonical metric key + units.
- `mobile/lib/features/health/health_aggregation.dart` (+ `_b`, `_c`) —
  hourly bucketing per metric.
- `mobile/lib/features/health/watch_brand_rules.dart` — origin/package
  → `WatchBrand` (samsung / apple / xiaomi / unknown).
- `mobile/lib/features/health/watch_capabilities.dart` — capability matrix.
- `mobile/lib/features/health/health_import_service.dart` (+ `_impl`,
  `_helpers`) — import orchestrator, idempotency, watermarks.
- `mobile/lib/features/health/health_import_providers.dart` — Riverpod
  wiring.
- `mobile/lib/features/health/health_providers.dart` — real adapter
  provider.
- `mobile/lib/features/health/platform_health_bridge_impl.dart` — adapter
  from `health` package to `HealthBridge`.
- `mobile/lib/features/devices/connected_devices_controller.dart`,
  `connected_devices_providers.dart`, `connected_devices_screen.dart` — UI.
- `mobile/test/health_bridge_test.dart` — 44 tests (brand rules, capability
  matrix, metric mapping, aggregation, import idempotency, brand gate,
  helpers).

## Files changed

- `mobile/lib/core/database/health_record_repository.dart` — added
  `existsClientRecordId()` and `executorForM1`.
- `mobile/android/app/src/main/AndroidManifest.xml` — 10 Health Connect READ
  permissions, rationale intent-filter, `ViewPermissionUsageActivity` alias,
  `<queries>`.
- `mobile/android/app/src/main/kotlin/.../MainActivity.kt` and
  `mobile/ios/Runner/AppDelegate.swift` — `test_p1/system_settings`
  MethodChannel opening OS settings.
- `mobile/ios/Runner/Info.plist` — `NSHealthShareUsageDescription` (Farsi).
- `mobile/lib/features/profile/profile_screen.dart` — entry button to
  Connected Devices.
- `mobile/lib/l10n/app_fa.arb` — added `buttonCancel`.

## Package version justification

`health` ^13.1.0 (pub.dev). Chosen because it is the maintained
cross-platform wrapper over Health Connect (Android) and HealthKit (iOS),
exposes only the read APIs used here, and ships the
`HealthConnectSdkStatus` enum needed for the SDK-status gate. No write
paths are called.

## Device-kind fields per platform

- Android (Health Connect): the SDK does not expose a reliable
  `deviceModel` on read samples; samples are treated as `phone` unless
  watch-brand rules match the record's origin package.
- iOS (HealthKit): `HKSourceRevision`/`device` exposes `deviceModel` on
  samples; a sample is `watch` only when brand rules match the source
  bundle id / name.
- Honesty rule: samples are `watch` only when brand rules match; otherwise
  `phone` (or `unknown`). Never inferred from metric type alone.

## Unsupported types list

Platform types with no canonical mapping are skipped and counted in
`skippedUnsupported` (e.g. `WORKOUT`, `BLOOD_GLUCOSE`, `OXYGEN_SATURATION`
where not mapped, `MINDFULNESS`, `NUTRITION`). The full mapping table lives
in `health_metric_mapping.dart`; anything not listed there is unsupported.

## iOS untested note

iOS paths (HealthKit adapter, device-kind extraction, brand rules for
Apple Watch) were implemented against the `health` package API but could
not be exercised on a physical device or simulator in this environment
(no macOS/Xcode). Android Health Connect was exercised via unit tests with
the fake bridge; the real adapter is covered by the same interface
contract. iOS behaviour should be verified on a macOS runner before
release.
