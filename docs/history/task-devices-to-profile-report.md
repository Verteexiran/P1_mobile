# Device status moved to Profile

## Choice
Kept the sync card (`SyncStatusCard`) as the moved device/sync status surface by
rendering it on `ProfileScreen` instead of `HomeScreen`. Home no longer renders
the device/sync status card; gauges, latest values, and record entry points remain.

## Files changed
- `mobile/lib/features/home/home_screen.dart`: removed `SyncStatusCard` usage/import.
- `mobile/lib/features/profile/profile_screen.dart`: added `SyncStatusCard` import and
  rendered it in the Profile device area, preserving pending count, sync button,
  and last sync time.

## Validation
- `flutter analyze`: no errors (only pre-existing info in manual_entry_screen.dart).
- `flutter test test/profile_screens_test.dart`: all passed.
"""