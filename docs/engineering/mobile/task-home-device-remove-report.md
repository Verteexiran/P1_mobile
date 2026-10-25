# Remove device entry from Home screen

## Before grep
`mobile/lib/features/home/*.dart` contained Home screen device entry:
- `home_screen.dart`: `AppButton(label: l.syncDevice, icon: Icons.devices_outlined, ... onPressed: () => context.push(AppRoutes.devices))`
- `sync_status_card.dart`: `SyncStatusCard` (moved/kept separate; not rendered on Home after prior task)

## After grep
`home_screen.dart` no longer references `syncDevice`, `SyncStatusCard`, or `وضعیت دستگاه`.
Remaining device references are only in `devices_screen.dart` and `sync_status_card.dart`, which are not rendered on Home.

## Changes
- Removed device entry button from `HomeScreen` build tree.
- Added `test/home_device_remove_test.dart` asserting device text is absent.
- Ran `flutter analyze`, `dart format`, and `flutter test test/home_device_remove_test.dart` (pass).

## Commit
Only Home files changed; committed as "Remove device entry from Home screen".
"""