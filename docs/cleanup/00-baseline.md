# Cleanup Phase 0 — Baseline

**Date:** 2026-10-25  
**Snapshot commit:** `9953509` (master)  
**Tag:** `pre-cleanup`  
**Branch:** `cleanup/restructure`  
**Bundle:** `C:\Users\Salar_vljd\Desktop\1\Test-P1-pre-cleanup.bundle` (25,573,888 bytes)  
**Bundle verify:** OK

```
 M backend/app/core/config.py
 M backend/app/models/health.py
 M backend/app/schemas/device.py
 M backend/app/schemas/health_record.py
 M backend/app/services/ai_service.py
 M backend/app/services/analytics_config.py
 M backend/app/services/device_service.py
 M backend/app/services/sync_service.py
 M backend/requirements.txt
 M backend/tests/contract_examples.py
 M backend/tests/test_ai_a9.py
 M backend/tests/test_analytics_api_a8.py
 M backend/tests/test_devices_a10.py
 M backend/tests/test_domain_a2_part1.py
 M backend/tests/test_domain_a2_part2.py
 M backend/tests/test_openapi_a3.py
 M backend/tests/test_readiness_a8.py
 M mobile/assets/branding/logo-1024.png
 M mobile/assets/branding/logo-foreground.png
 M mobile/assets/branding/logo-white.png
 D mobile/docs/engineering/mobile/task-f03-report.md
 D mobile/docs/engineering/mobile/task-f05-report.md
 D mobile/docs/engineering/mobile/task-profile-cleanup-report.md
 M mobile/lib/app/app.dart
 M mobile/lib/app/constants.dart
 M mobile/lib/core/database/local_database.dart
 M mobile/lib/core/features/sync/sync_engine.dart
 M mobile/lib/core/network/profile_dtos.dart
 M mobile/lib/core/network/sync_dtos.dart
 D mobile/lib/features/home/devices_screen.dart
 M mobile/lib/features/onboarding/onboarding_controller.dart
 M mobile/lib/features/profile/connected_devices_screen.dart
 M mobile/lib/features/profile/profile_screen.dart
 M mobile/lib/features/records/data/health_record_repository.dart
 M mobile/lib/features/records/manual_entry_screen.dart
 M mobile/lib/features/records/records_list_controller.dart
 M mobile/lib/l10n/app_fa.arb
 M mobile/lib/l10n/gen/app_localizations.dart
 M mobile/lib/l10n/gen/app_localizations_fa.dart
 M mobile/test/app_test.dart
 M mobile/test/records_local_test.dart
 M mobile/test/records_screens_test.dart
 M mobile/test/router_redirect_test.dart
?? alembic.ini
?? backend/alembic/versions/b1c2d3e4f5a6_b1_device_kind_brand_data_platform.py
?? backend/app/services/ai_providers/
?? backend/check_alembic.py
?? backend/check_db.py
?? docs/adr/ADR-0010-ai-provider-seam.md
?? docs/engineering/mobile/ai-architecture-assessment.md
?? docs/engineering/mobile/connected-devices-test-checklist.md
?? docs/engineering/mobile/task-duplicate-record-fix-report.md
?? docs/engineering/mobile/task-f03-report.md
?? docs/engineering/mobile/task-f05-report.md
?? docs/engineering/mobile/task-f06-report.md
?? docs/engineering/mobile/task-f11-report.md
?? docs/engineering/mobile/task-home-device-remove-report.md
?? docs/engineering/mobile/task-m1-health-bridge-report.md
?? docs/engineering/mobile/task-m3-report.md
?? docs/engineering/mobile/task-profile-cleanup-report.md
?? docs/engineering/mobile/task-report-delete-persist-report.md
?? docs/engineering/mobile/task-report-options-fix-report.md
?? docs/engineering/task-problems-16-report.md
?? mobile/analyze_output.txt
?? mobile/lib/core/features/connected_devices/connected_devices_controller.dart
?? mobile/lib/core/features/connected_devices/connected_devices_providers.dart
?? mobile/lib/core/features/connected_devices/connected_devices_state.dart
?? mobile/lib/core/features/devices/devices_controller.dart
?? mobile/lib/core/features/health/health_aggregation_b.dart
?? mobile/lib/core/features/health/health_aggregation_c.dart
?? mobile/lib/core/features/health/health_import_helpers.dart
?? mobile/lib/core/features/health/health_import_providers.dart
?? mobile/lib/core/features/health/health_import_service.dart
?? mobile/lib/core/features/health/health_import_service_impl.dart
?? mobile/lib/core/features/health/health_package_bridge_impl.dart
?? mobile/lib/core/features/health/health_platform.dart
?? mobile/lib/core/features/health/health_providers.dart
?? mobile/lib/core/features/health/health_sample.dart
?? mobile/lib/core/features/health/platform_health_bridge.dart
?? mobile/lib/core/features/health/platform_health_bridge_impl.dart
?? mobile/lib/core/features/health/watch_brand_rules.dart
?? mobile/lib/core/features/health/watch_capabilities.dart
?? mobile/test/devices_repository_test.dart
?? mobile/test/home_device_remove_test.dart
```
---

## Step 1 — Repository State

### `git status --short`

### `git branch -a`
```
* master
```

### `git log --oneline -15`
```
6036a89 (HEAD -> master) Fix: repair connected devices screen and remove DevicesScreen leftovers
fefe2be Verify: one device area task completion
c0634ec Fix: Jalali picker weekday labels in Farsi
9fce4b3 Fix: Jalali picker overflow and vertical text
561128b Fix: Jalali calendar for all date inputs
c2c576d Fix: SpO2 chart axis max is 100%
8f2f9da Remove device entry from Home screen
426be58 Move device status from Home to Profile
82a2602 Fix: duplicate health record in history
2ef9f4e feat(mobile): add steps and sleep as first-class manual-entry metrics
72990ac Remove resting heart rate from mobile UI and import mappings
4588b9e Fix: insights 3x3 metric grid, color-only selection feedback
d2a874e Fix: resolve all analyzer errors and restore flutter run
32b03b7 Fix: restore debug build after recent UI prompts
bc1713f Format: apply dart format to test files
```

### `git stash list`
```
(empty)
```

---

## Step 2 — Secret and Junk Check

### Tracked secret files
None found. `git ls-files` searched for: `key.properties`, `*.keystore`, `*.jks`, `.env`, `local.properties` — zero matches.

**No STOP triggered.** No secret files are tracked.

### Tracked junk files
None found. `git ls-files` searched for: `*.db`, `*.tar.gz`, `*.bak`, `analyze_output*.txt`, `*.apk`, `*.aab`, `*.ipa`, `build/`, `.dart_tool/`, `.venv/`, `__pycache__/` — zero matches.

No non-secret junk is tracked; everything listed below is untracked and/or gitignored.


---

## Step 3 — Baseline Checks (pre-existing, recorded before any cleanup changes)

### Backend (venv active: `backend/.venv`)

#### `python -m pytest -q`
```
625 passed in 26.08s
```
- Passed: 625 | Failed: 0 | Skipped: 0 | Duration: 26.08s  
- Failing tests: none  
- Pre-existing failures: none

#### `ruff check .`
```
All checks passed!
```
- Issue count: 0  
- Pre-existing failures: none

### Mobile (Flutter at `C:\src\flutter\bin\flutter.bat`; `flutter` not on PATH, full path used)

#### `flutter pub get`
```
Got dependencies!
23 packages have newer versions incompatible with dependency constraints.
```
- Result: success

#### `flutter analyze`
```
No issues found! (ran in 4.1s)
```
- Errors: 0 | Warnings: 0 | Infos: 0 | Total: 0  
- Pre-existing failures: none

#### `dart format --output=none --set-exit-if-changed .`
```
Formatted 182 files (0 changed) in 0.58 seconds.
```
- Files that would change: 0  
- Pre-existing failures: none

#### `flutter test`
```
All tests passed!
```
(Final counter: +344 tests, all green)  
- Passed: 344 | Failed: 0  
- Failing tests: none  

---

## Step 4 — Gitignore Check

### Root `.gitignore` (existing)
Covered: `__pycache__/`, `*.py[cod]`, `*.egg-info/`, `.venv/`, `venv/`, `.pytest_cache/`, `.ruff_cache/`, `*.db`, `*.sqlite`, `.env`, `.env.*`, `.dart_tool/`, `.flutter-plugins`, `.flutter-plugins-dependencies`, `.pub-cache/`, `.pub/`, `build/`, `.gradle/`, `local.properties`, `key.properties`, `*.jks`, `*.keystore`, `*.iml`, `.idea/`, `build/`, `mobile/build/`, `app/build/`, `captures/`, `*.apk`, `*.aab`, `*.ap_`, `*.dex`, `*.xcworkspace/`, `*.xcuserstate`, `DerivedData/`, `build/`, `mobile/ios/Pods/`, `*.ipa`, `*.dSYM.zip`, `Pods/`, `.DS_Store`, `Thumbs.db`, `.vscode/*`, `!.vscode/extensions.json`, `*.swp`

### Missing lines added to root `.gitignore`
```
# Junk / build artifacts
analyze_output*.txt
*.tar.gz
*.bak
```

### `mobile/.gitignore`
Already covers: `.dart_tool/`, `/build/`, `.flutter-plugins-dependencies`, etc. No missing lines needed for the required list.

### `backend/.gitignore`
Does not exist; root `.gitignore` patterns (`*.db`, `.env`, `.venv/`, `__pycache__/`, `.pytest_cache/`, `.ruff_cache/`) already cover backend needs.

### Verification with `git check-ignore -v`
```
=== mobile/analyze_output.txt ===
.gitignore:57:analyze_output*.txt	mobile/analyze_output.txt
=== testp1.db (root) ===
.gitignore:9:*.db	testp1.db
=== backend/.venv ===
.gitignore:5:.venv/	backend/.venv
```

---

## Step 5 — Snapshot Commit and Tag

1. `git add -A` staged all source and docs. Junk/secret files (per Steps 2 and 4) were not staged because they are gitignored (`mobile/analyze_output.txt`, `*.db`, `.venv/`, `build/`, `.dart_tool/`, etc.).
2. `git status --short` after add showed 86 files staged — all source/docs, no junk or secrets.
3. Commit: `9953509` — "Snapshot: working state before cleanup (baseline numbers in docs/cleanup/00-baseline.md)" — 86 files changed, 4712 insertions, 1140 deletions.
4. Tag `pre-cleanup` created on commit `9953509`.
5. Backup bundle: `C:\Users\Salar_vljd\Desktop\1\Test-P1-pre-cleanup.bundle` — 25,573,888 bytes. `git bundle verify` passed: "The bundle records a complete history." / "...is okay".
6. Created and switched to branch `cleanup/restructure`. Current branch: `cleanup/restructure`.

---

## Baseline Table: Check | Result | Pre-existing failures

| Check | Result | Pre-existing failures |
|---|---|---|
| backend `pytest -q` | 625 passed, 0 failed, 0 skipped, 26.08s | none |
| backend `ruff check .` | 0 issues | none |
| backend `ruff format --check .` | 2 files would change (`check_alembic.py`, `check_db.py`) | 2 files |
| mobile `flutter analyze` | 0 errors, 0 warnings, 0 infos | none |
| mobile `dart format --set-exit-if-changed` | 0 files would change | none |
| mobile `flutter test` | 344 passed, 0 failed | none |
| mobile `flutter build apk --debug` | FAILED — `Error: Error when reading '/main.dart'` | yes (build broken) |

---

## Untracked / Junk Files Found

| File | Reason it is junk |
|---|---|
| `mobile/analyze_output.txt` | Flutter analyze output artifact; regenerated on every `flutter analyze` run |
| `testp1.db` (root) | SQLite database file; local development artifact (already gitignored by `*.db`) |
| `backend/testp1.db` | SQLite database file; local development artifact (already gitignored by `*.db`) |
| `backend/.venv/` | Python virtual environment; should not be tracked (already gitignored) |
| `backend/__pycache__/` | Python bytecode cache (already gitignored) |
| `backend/.pytest_cache/` | pytest cache (already gitignored) |
| `backend/.ruff_cache/` | ruff cache (already gitignored) |
| `mobile/build/` | Flutter build output (already gitignored) |
| `mobile/.dart_tool/` | Dart tool artifacts (already gitignored) |

