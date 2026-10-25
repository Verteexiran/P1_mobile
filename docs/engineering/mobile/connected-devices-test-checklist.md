# Connected devices — test checklist (M3)

This checklist is the evidence gate for the brand × platform matrix in
`mobile/lib/core/features/health/watch_capabilities.dart`. A row marked
`unverified` or `dependsOnWatchApp` may be changed to `supported` **only**
after the matching row below is filled in with name, date, device, and OS
version.

## Verification column format
`verified by (name, date, device, OS version)` — leave blank until tested on a
real device; do not guess.

## Brand × OS matrix

### Android

| # | Combination | Steps | Expected result | verified by (name, date, device, OS version) |
|---|-------------|-------|-----------------|---------------------------------------------|
| A1 | Phone card with Samsung Health data | 1. Open Profile → Connected devices. 2. Tap Connect and grant all Health Connect permissions. 3. Run Import now. | Phone card shows Connected; allowed data types list includes the Samsung Health metrics; record count > 0; last import time set. |  |
| A2 | Samsung Galaxy Watch | 1. Pair a Galaxy Watch to the phone and let Samsung Health sync. 2. Open Connected devices, refresh, import. | Watch brand row for Samsung shows as having data; imported records carry Samsung origin; Insights shows new values. |  |
| A3 | Xiaomi (Mi Fitness or Zepp Life with Health Connect sync on) | 1. Install Mi Fitness or Zepp Life and enable Health Connect sync. 2. Open Connected devices, connect, import. | Xiaomi row is enabled (depends on watch app); if Health Connect receives data, import succeeds; otherwise shows no data without crashing. |  |
| A4 | Apple Watch row shown disabled | 1. Open Connected devices on Android. 2. Look at the Apple brand row. | Apple row is disabled and shows the not-possible-on-platform reason (no crash, no enable button). |  |

### iOS

| # | Combination | Steps | Expected result | verified by (name, date, device, OS version) |
|---|-------------|-------|-----------------|---------------------------------------------|
| I1 | Phone card | 1. Open Profile → Connected devices on a real iPhone. 2. Tap Connect, grant HealthKit permissions. 3. Run Import now. | Phone card shows Connected; allowed types listed; record count > 0. |  |
| I2 | Apple Watch | 1. Use a real iPhone paired with an Apple Watch that has data. 2. Connect, import. | Apple brand row shows data; imported records carry Apple origin; brand detection resolves to Apple. |  |
| I3 | Xiaomi via Apple Health | 1. Install Mi Fitness/Zepp on iOS and allow it to write to Apple Health. 2. Connect, import. | Row is unverified until tested: expected either Xiaomi-branded records import, or a clean "no data" result. Record outcome here. |  |
| I4 | Samsung row disabled | 1. Open Connected devices on iOS. 2. Look at the Samsung brand row. | Samsung row is disabled with the not-possible-on-platform reason. |  |

## Cross-cutting scenarios

| # | Scenario | Steps | Expected result | verified by |
|---|----------|-------|-----------------|-------------|
| S1 | Disconnect and reconnect | 1. Connect and import. 2. Tap Disconnect (confirm). 3. Observe record count cleared from card but records remain in history. 4. Connect again and import. | After disconnect: phone status not connected, count 0, imported records still visible in Records/Insights. After reconnect: import succeeds and count reflects new import. |  |
| S2 | Permission revoked from system settings | 1. Connect and import. 2. Open system settings via the in-app button (or OS settings) and revoke Health Connect/HealthKit permission. 3. Return to app, refresh. | Phone status becomes not connected / needs permission; no crash; re-connect flow re-requests permission. |  |
| S3 | Health Connect / Apple Health with no data | 1. Grant permissions on a device with no health data. 2. Run Import now. | Import completes with 0 new records and shows the "nothing new" sentence; no error; no invented data. |  |
| S4 | Records pending then synced | 1. Import while offline (or with sync disabled). 2. Records appear locally. 3. Go online / trigger sync. | Locally imported records are pushed by the existing sync pipeline; server reflects them; no duplicate client_record_id. |  |
| S5 | Data visible in Insights | 1. Import at least one metric (e.g. steps or heart rate). 2. Open Insights tab. | Imported values appear in Insights with correct units and timestamps; no medical interpretation text. |  |

## Creating test data when no watch is available

- Samsung Health (Android): open Samsung Health → enter manual measurements (weight, blood pressure, glucose, temperature) and add a manual workout/steps entry; ensure Samsung Health writes to Health Connect (Settings → Health Connect → sync).
- Phone steps: walk with the phone for a few minutes, or use the OS step counter; then sync to Health Connect/Apple Health.
- iOS: use the Health app → Browse → add a manual data point (e.g. weight, sleep) or record steps via a short walk; paired Apple Watch data requires a real watch.

## Privacy checks (M3)
- No health values, tokens, or AI text are logged anywhere in the mobile app.
- Imported data stays user-scoped (records are owned by the signed-in user; foreign ids read as not-found).
- Disconnect keeps already-imported records; it only resets connection status and counters, then offers opening system settings to revoke the OS permission.
