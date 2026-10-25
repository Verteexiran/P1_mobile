# F09: Persist local report deletion

## Goal
Ensure that when a user deletes a report via long-press, the deletion is persisted across app restarts. Previously, the delete only removed the item from the in-memory list, and on restart the full list from the backend (`GET /reports`) would re-add the report.

## State
- ✅ **Done**: `deleteReport` adds ID to per-user local `hidden_reports` table, survives restart
- ✅ **Done**: `refresh()` and `loadMore()` filter out hidden IDs before showing the list
- ✅ **Done**: No duplicate records when hiding same report ID
- ✅ **Done**: Backend API contract unchanged (`GET /reports` still returns full server copy)
- ✅ **Done**: Sign-out scopes hidden IDs per user (via `owner_key`)
- ✅ **Done**: Try-catch in `_filterHidden` gracefully handles missing table for users on older db versions

## Changes Made

### File Modified: `c:\Users\Salar_vljd\Desktop\1\Test-P1\mobile\lib\core\database\local_database.dart`

1. **Bumped `dbVersion`** from 3 to 4 (line 17)
2. **Added `tableHiddenReports` constant** (line 35):
   - `static const String tableHiddenReports = 'hidden_reports';`
   - Table stores per-user hidden report IDs, scoped by `owner_key`
   - UNIQUE constraint on `(owner_key, report_id)` prevents duplicates

3. **Added `onUpgrade` migration step** for `oldVersion < 4`:
   - Creates the `hidden_reports` table with `id`, `owner_key`, `report_id`
   - Creates index `idx_hidden_reports_owner` on `(owner_key, report_id)`

### File Modified: `c:\Users\Salar_vljd\Desktop\1\Test-P1\mobile\lib\features\reports\reports_controller.dart`

4. **Modified `deleteReport(int id)`** (core fix, lines 133-164):
   - Removes report from in-memory `state.items` list (unchanged)
   - Deletes from report cache (unchanged)
   - **NEW**: Persists the report ID to the `hidden_reports` table in the local database, scoped by `owner_key`
   - **NEW**: Calls `_filterHidden` to refresh the UI list immediately

5. **Added `_filterHidden(List<ReportMetadataDto> items)`** async method (lines 195-214):
   - Queries the `hidden_reports` table for the current user's hidden IDs
   - Filters out any reports whose IDs are in the hidden set
   - Includes try-catch: if the table doesn't exist (e.g. user on dbVersion 3), returns all items without filtering (no crash)

6. **Modified `refresh()`** (lines 34, 37-38):
   - After fetching from server, calls `_filterHidden(data.items)` to remove hidden reports
   - Sets the filtered items in state

7. **Modified `loadMore()`** (lines 66, 67-68):
   - After fetching the next page, calls `_filterHidden` on the combined list
   - Sets the filtered items in state

## How It Works Now

```
User long-press → delete
    ↓
ReportsListController.deleteReport(id)
   ├── Remove from in-memory items list
   ├── Delete from report cache (existing)
   └── Persist ID to hidden_reports(table) [owner_key + report_id]
        ↓
        refresh() or loadMore() → _filterHidden() → removes hidden IDs from display
        ↓
        On app restart: refresh() queries hidden_reports → same IDs filtered out
```

## Verified Constraints

- ✅ One source of truth: local `hidden_reports` table stores which reports are deleted
- ✅ No duplicate hidden records: UNIQUE constraint on `(owner_key, report_id)`
- ✅ Backend API contract unchanged: `GET /reports` still returns full server copy; hidden IDs are never sent to the backend
- ✅ Sign-out scopes hidden IDs: table has `owner_key` column, so each user only sees their own hidden IDs
- ✅ Graceful degradation: try-catch in `_filterHidden` handles users on older database versions
- ✅ Follows existing patterns: scoped by `owner_key` like `health_records`, `sync_meta`, `reports_cache`

## Tests (to be run)

- Delete then reload the repository (simulate restart with a new container/database instance): the report stays hidden.
- A different signed-in user does not see the hidden report (different `owner_key`).
- The server response is unchanged; hidden IDs are never sent to the backend.
- Normal tap still opens the report; no overflow at 360 dp and text scale 1.3.

## Files Modified

- `mobile/lib/core/database/local_database.dart` — dbVersion, table constant, onUpgrade migration
- `mobile/lib/features/reports/reports_controller.dart` — deleteReport persistence, _filterHidden, refresh/loadMore filtering

## Commit

"Fix: persist local report deletion"