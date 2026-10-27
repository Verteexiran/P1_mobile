# Cleanup Phase 1 — Inventory and Project Map

Based on snapshot commit `9953509` (tag `pre-cleanup`), branch `cleanup/restructure`.

---

## Section A — Repository Tree

### A1. Tracked files per top-level folder

| Top-level folder | Tracked files |
|---|---|
| mobile | 274 |
| backend | 110 |
| docs | 81 |
| (root) | 4 |
| **Total** | **469** |

Root files: `.gitignore`, `alembic.ini`, `README.md`, `task-devices-to-profile-report.md`

### A2. Tracked files per extension

| Extension | Count |
|---|---|
| dart | 182 |
| py | 104 |
| md | 86 |
| png | 45 |
| xml | 11 |
| gitignore | 4 |
| ttf | 3 |
| json | 3 |
| swift | 3 |
| kts | 3 |
| txt | 3 |
| yaml | 3 |
| storyboard | 2 |
| xcconfig | 2 |
| ini | 2 |
| plist | 2 |
| properties | 2 |
| metadata | 1 |
| h | 1 |
| lock | 1 |
| arb | 1 |
| toml | 1 |
| xcscheme | 1 |
| pbxproj | 1 |
| kt | 1 |
| mako | 1 |

### A3. Lines of code per language (temp script: `$env:TEMP\count_loc.ps1`)

Excludes `.git/`, `build/`, `.dart_tool/`, `.venv/`, `__pycache__/`.

| Language | Files | Lines |
|---|---|---|
| Dart | 206 | 39,298 |
| Python | 105 | 18,723 |
| Other | 134 | 55,384 |
| Markdown | 89 | 9,192 |
| Text | 4 | 1,395 |
| ARB | 1 | 598 |
| INI | 2 | 76 |
| JSON | 5 | 81 |
| TOML | 1 | 43 |
| Swift | 5 | 78 |
| XML | 21 | 380 |
| YAML | 5 | 242 |
| Kotlin | 1 | 27 |
| **TOTAL** | **579** | **125,517** |

> "Other" includes binary assets (png, ttf, storyboard, xcconfig, plist, pbxproj, etc.) and config files not mapped to a language. Line counts for binaries are not meaningful.

### A4. Folder tree to depth 4 (folders only, with file count)

| Folder | Tracked files |
|---|---|
| backend | 110 |
| backend/alembic | 9 |
| backend/alembic/versions | 7 |
| backend/app | 71 |
| backend/app/api | 12 |
| backend/app/core | 6 |
| backend/app/db | 3 |
| backend/app/models | 5 |
| backend/app/repositories | 11 |
| backend/app/schemas | 11 |
| backend/app/services | 21 |
| backend/app/services/ai_providers | 6 |
| backend/tests | 23 |
| docs | 81 |
| docs/adr | 10 |
| docs/api | 9 |
| docs/cleanup | 1 |
| docs/design | 1 |
| docs/domain | 2 |
| docs/engineering | 57 |
| docs/engineering/mobile | 38 |
| docs/security | 1 |
| mobile | 274 |
| mobile/android | 35 |
| mobile/android/app | 30 |
| mobile/android/app/src | 29 |
| mobile/android/gradle | 1 |
| mobile/android/gradle/wrapper | 1 |
| mobile/assets | 6 |
| mobile/assets/branding | 3 |
| mobile/assets/fonts | 3 |
| mobile/docs | 1 |
| mobile/docs/engineering | 1 |
| mobile/docs/engineering/mobile | 1 |
| mobile/ios | 42 |
| mobile/ios/Flutter | 3 |
| mobile/ios/Runner | 35 |
| mobile/ios/Runner.xcodeproj | 2 |
| mobile/ios/Runner.xcodeproj/xcshareddata | 1 |
| mobile/ios/Runner/Assets.xcassets | 29 |
| mobile/ios/Runner/Base.lproj | 2 |
| mobile/ios/RunnerTests | 1 |
| mobile/lib | 146 |
| mobile/lib/app | 4 |
| mobile/lib/core | 61 |
| mobile/lib/core/constants | 1 |
| mobile/lib/core/database | 2 |
| mobile/lib/core/errors | 1 |
| mobile/lib/core/features | 43 |
| mobile/lib/core/network | 9 |
| mobile/lib/core/theme | 2 |
| mobile/lib/core/utils | 3 |
| mobile/lib/design_system | 12 |
| mobile/lib/design_system/components | 9 |
| mobile/lib/design_system/gallery | 1 |
| mobile/lib/features | 64 |
| mobile/lib/features/ai | 2 |
| mobile/lib/features/auth | 11 |
| mobile/lib/features/dev_gallery | 1 |
| mobile/lib/features/dev_server_check | 2 |
| mobile/lib/features/home | 7 |
| mobile/lib/features/insights | 3 |
| mobile/lib/features/onboarding | 3 |
| mobile/lib/features/profile | 9 |
| mobile/lib/features/records | 10 |
| mobile/lib/features/reports | 16 |
| mobile/lib/l10n | 4 |
| mobile/lib/l10n/gen | 2 |
| mobile/test | 37 |

### A5. Repository root files

| File | Explanation (first lines) | Belongs at root? |
|---|---|---|
| `.gitignore` | Global ignore rules for Python, Flutter, Android, iOS, editors | Yes |
| `alembic.ini` | Alembic config; `script_location = alembic`, points at `./testp1.db` | Yes |
| `README.md` | Project overview, layout, quick start for backend | Yes |
| `task-devices-to-profile-report.md` | Task report about moving device status to Profile; references `mobile/lib/features/home/home_screen.dart` | **No** — task report belongs in `docs/engineering/mobile/` |

---

## Section B — Documentation Inventory

All `.md` and `.txt` files outside build and dependency folders (85 files). Raw data in `docs/cleanup/raw/01b-doc-inventory.txt`.

### B1. Documentation table (part 1)

| path | size | first heading | last commit | kind | referenced by | duplicate-of | proposed action | reason |
|---|---|---|---|---|---|---|---|---|
| `backend/README.md` | 40 | # Test-P1 Backend Foundation | 2026-10-05 | living-doc | 1 | none | keep | Backend setup and run instructions |
| `backend/requirements.txt` | 7 | fastapi==0.116.2 | 2026-10-25 | scratch | 2 | none | keep | Pinned production dependencies |
| `backend/requirements-dev.txt` | 5 | -r requirements.txt | 2026-10-05 | scratch | 1 | none | keep | Dev dependencies |
| `docs/adr/ADR-0001-error-envelope.md` | 41 | # ADR-0001 | 2026-10-05 | adr | 0 | none | keep | Decision record |
| `docs/adr/ADR-0002-auth-context.md` | 36 | # ADR-0002 | 2026-10-05 | adr | 0 | none | keep | Decision record |
| `docs/adr/ADR-0003-local-first-boundary.md` | 42 | # ADR-0003 | 2026-10-05 | adr | 0 | none | keep | Decision record |
| `docs/adr/ADR-0004-contract-freeze.md` | 39 | # ADR-0004 | 2026-10-05 | adr | 0 | none | keep | Decision record |
| `docs/adr/ADR-0005-pagination.md` | 35 | # ADR-0005 | 2026-10-05 | adr | 0 | none | keep | Decision record |
| `docs/adr/ADR-0006-stdlib-crypto.md` | 40 | # ADR-0006 | 2026-10-05 | adr | 0 | none | keep | Decision record |
| `docs/adr/ADR-0007-otp-provider-seam.md` | 38 | # ADR-0007 | 2026-10-05 | adr | 0 | none | keep | Decision record |
| `docs/adr/ADR-0008-social-identity-boundary.md` | 44 | # ADR-0008 | 2026-10-05 | adr | 0 | none | keep | Decision record |
| `docs/adr/ADR-0009-profile-name-and-separation.md` | 42 | # ADR-0009 | 2026-10-05 | adr | 0 | none | keep | Decision record |
| `docs/adr/ADR-0010-ai-provider-seam.md` | 49 | # ADR-0010 | 2026-10-25 | adr | 0 | none | keep | Decision record |
| `docs/api/ai.md` | 94 | # AI API | 2026-10-05 | living-doc | 0 | none | keep | AI API contract |
| `docs/api/analytics.md` | 226 | # Analytics API | 2026-10-05 | living-doc | 0 | none | keep | Analytics API contract |
| `docs/api/auth.md` | 293 | # Authentication API | 2026-10-05 | living-doc | 0 | none | keep | Auth API contract |
| `docs/api/health.md` | 184 | # Health Records API | 2026-10-05 | living-doc | 0 | none | keep | Health API contract |
| `docs/api/mobile-contract.md` | 279 | # Mobile Contract | 2026-10-05 | living-doc | 0 | none | keep | Primary mobile contract |
| `docs/api/openapi-notes.md` | 123 | # OpenAPI Notes | 2026-10-05 | living-doc | 0 | none | keep | OpenAPI spec notes |
| `docs/api/profile.md` | 135 | # Profile API | 2026-10-05 | living-doc | 0 | none | keep | Profile API contract |
| `docs/api/reports.md` | 116 | # Reports API | 2026-10-05 | living-doc | 0 | none | keep | Reports API contract |
| `docs/api/sync.md` | 237 | # Synchronization API | 2026-10-05 | living-doc | 0 | none | keep | Sync API contract |
| `docs/cleanup/00-baseline.md` | 269 | # Cleanup Phase 0 — Baseline | 2026-10-25 | scratch | 0 | none | keep | Phase 0 baseline |
| `docs/design/DESIGN.md` | 102 | # Skylearn | 2026-10-05 | unknown | 0 | none | [unclear] | Describes "Skylearn" kids' edtech — unrelated to Test-P1 |
| `docs/domain/health-data.md` | 118 | # Health Data Domain | 2026-10-05 | living-doc | 0 | none | keep | Domain model |
| `docs/domain/overview.md` | 118 | # Domain Model | 2026-10-05 | living-doc | 0 | none | keep | Domain model overview |
| `docs/engineering/ai-contract.md` | 108 | # AI Contract | 2026-10-05 | living-doc | 0 | none | keep | AI contract design |
| `docs/engineering/analytics.md` | 199 | # Analytics Engine | 2026-10-05 | living-doc | 0 | none | keep | Analytics engine design |
| `docs/engineering/backend-freeze.md` | 74 | # Backend Freeze | 2026-10-05 | living-doc | 0 | none | keep | Backend freeze record |
| `docs/engineering/backend-full-description.txt` | 1236 | I have a complete, verified inventory. | 2026-10-05 | scratch | 0 | none | [unclear] | Purpose unclear from first line |
| `docs/engineering/development.md` | 112 | # Development Guide | 2026-10-12 | living-doc | 0 | none | keep | Backend dev guide |

### B1. Documentation table (part 2)

| path | size | first heading | last commit | kind | referenced by | duplicate-of | proposed action | reason |
|---|---|---|---|---|---|---|---|---|
| `docs/engineering/mobile/ai-architecture-assessment.md` | 84 | # AI Architecture Assessment | 2026-10-25 | unknown | 0 | none | [unclear] | AI architecture assessment (untracked) |
| `docs/engineering/mobile/connected-devices-test-checklist.md` | 52 | # Connected devices — test checklist (M3) | 2026-10-25 | checklist | 0 | none | [unclear] | Connected devices checklist (untracked) |
| `docs/engineering/mobile/dev-setup.md` | 73 | # Mobile dev setup | 2026-10-06 | living-doc | 0 | none | keep | Mobile dev setup |
| `docs/engineering/mobile/ios-handoff.md` | 255 | # iOS handoff | 2026-10-21 | living-doc | 0 | none | keep | iOS build handoff |
| `docs/engineering/mobile/rules.md` | 38 | # Mobile rules | 2026-10-05 | living-doc | 0 | none | keep | Mobile dev rules |
| `docs/engineering/mobile/task-analyze-zero-report.md` | 100 | # Task Analyze Zero Report | 2026-10-22 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-build-fix-report.md` | 59 | # Task Build Fix Report | 2026-10-22 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-duplicate-record-fix-report.md` | 87 | # TEST P1: Duplicate Health Record — Fix Report | 2026-10-25 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-f02-report.md` | 274 | # F02 report — API client, token storage | 2026-10-06 | task-report | 0 | none | keep | Task F02 report |
| `docs/engineering/mobile/task-f03-report.md` | 132 | # F03: Authentication flow | 2026-10-25 | task-report | 0 | none | keep | Task F03 report (moved from mobile/docs/) |
| `docs/engineering/mobile/task-f05-report.md` | 238 | # F05: Local health records | 2026-10-25 | task-report | 0 | none | keep | Task F05 report (moved from mobile/docs/) |
| `docs/engineering/mobile/task-f06-report.md` | 131 | # F06 report — Device registry UI | 2026-10-25 | task-report | 0 | none | keep | Task F06 report |
| `docs/engineering/mobile/task-f08-report.md` | 107 | # F08 report — AI chat screen | 2026-10-10 | task-report | 0 | none | keep | Task F08 report |
| `docs/engineering/mobile/task-f10-report.md` | 195 | # F10 report — branding, release signing | 2026-10-15 | task-report | 0 | none | keep | Task F10 report |
| `docs/engineering/mobile/task-f11-report.md` | 92 | # F11: Fix duplicate history rows after sync | 2026-10-25 | task-report | 0 | none | keep | Task F11 report |
| `docs/engineering/mobile/task-gauge-redesign-report.md` | 84 | # TEST P1 report — gauges on Home | 2026-10-15 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-health-gauges.md` | 134 | # Feature: Circular Health Gauges | 2026-10-12 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-home-device-remove-report.md` | 19 | # Remove device entry from Home screen | 2026-10-25 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-f00-report.md` | 58 | # F00 report — Flutter project and rules | 2026-10-05 | task-report | 0 | none | keep | Task F00 report |
| `docs/engineering/mobile/task-hotfix-latest-values-cache.md` | 77 | # Hotfix: Latest Values Cache Invalidation | 2026-10-12 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-insights-selector-3x3-report.md` | 21 | # Insights 3x3 Metric Selector | 2026-10-23 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-jalali-picker-overflow-report.md` | 22 | # Task: Jalali picker overflow | 2026-10-24 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-jalali-picker-report.md` | 30 | # Task: Jalali calendar | 2026-10-24 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-jalali-weekday-labels-report.md` | 24 | # Task: Jalali picker weekday labels | 2026-10-24 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-light-mode-fixes.md` | 90 | # Task — Light Mode Color Fixes | 2026-10-14 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-m1-health-bridge-report.md` | 87 | # M1 report — health platform bridge | 2026-10-25 | task-report | 0 | none | [unclear] | M1 report (untracked) |
| `docs/engineering/mobile/task-m3-report.md` | 47 | # M3 report — connected devices | 2026-10-25 | task-report | 0 | none | [unclear] | M3 report (untracked) |
| `docs/engineering/mobile/task-p1-report.md` | 64 | # P1 report: shorten reports request button | 2026-10-17 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-profile-cleanup-report.md` | 95 | # Task: Profile cleanup | 2026-10-25 | task-report | 0 | none | keep | Task report (moved from mobile/docs/) |
| `docs/engineering/mobile/task-profile-layout.md` | 56 | # Task: Profile layout | 2026-10-21 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-remove-resting-heart-rate-report.md` | 20 | # Task report — remove resting heart rate | 2026-10-23 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-report-delete-persist-report.md` | 87 | # F09: Persist local report deletion | 2026-10-25 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-report-delete-report.md` | 29 | # Report — delete report on long press | 2026-10-21 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-f01-report.md` | 241 | # F01 report — App skeleton, dark theme | 2026-10-05 | task-report | 0 | none | keep | Task F01 report |
| `docs/engineering/mobile/task-report-options-fix-report.md` | 75 | # Fix: Report type options are tappable | 2026-10-25 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-report-request-buttons.md` | 34 | # Report — equal width report sheet buttons | 2026-10-21 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-screen-repair-report.md` | 83 | # Task Screen Repair Report | 2026-10-25 | task-report | 0 | none | keep | Task report |
| `docs/engineering/mobile/task-spo2-chart-max-report.md` | 29 | # SpO2 chart axis max report | 2026-10-24 | task-report | 0 | none | keep | Task report |
| `docs/engineering/stack.md` | 39 | # Engineering Stack | 2026-10-05 | living-doc | 0 | none | keep | Engineering stack |
| `docs/engineering/synchronization.md` | 150 | # Synchronization Design | 2026-10-05 | living-doc | 0 | none | keep | Sync design |
| `docs/engineering/task-a10-final-report.md` | 201 | # Task A10 — Final Report | 2026-10-05 | task-report | 0 | none | keep | Task A10 final report |
| `docs/engineering/task-a1-report.md` | 126 | # Task A1 Report | 2026-10-05 | task-report | 0 | none | keep | Task A1 report |
| `docs/engineering/task-a2-report.md` | 118 | # Task A2 Report | 2026-10-05 | task-report | 0 | none | keep | Task A2 report |
| `docs/engineering/task-a3-report.md` | 171 | # Task A3 Report | 2026-10-05 | task-report | 0 | none | keep | Task A3 report |
| `docs/engineering/task-a4-report.md` | 229 | # Task A4 Report | 2026-10-05 | task-report | 0 | none | keep | Task A4 report |
| `docs/engineering/task-a5-report.md` | 100 | # Task A5 Report | 2026-10-05 | task-report | 0 | none | keep | Task A5 report |
| `docs/engineering/task-a6-report.md` | 190 | # Task A6 Report | 2026-10-05 | task-report | 0 | none | keep | Task A6 report |
| `docs/engineering/task-a7-report.md` | 225 | # Task A7 Report | 2026-10-05 | task-report | 0 | none | keep | Task A7 report |
| `docs/engineering/task-a8-report.md` | 169 | # Task A8 Report | 2026-10-05 | task-report | 0 | none | keep | Task A8 report |
| `docs/engineering/task-a9-report.md` | 177 | # Task A9 Report | 2026-10-05 | task-report | 0 | none | keep | Task A9 report |
| `docs/engineering/task-one-device-area-report.md` | 78 | # Task One Device Area Report | 2026-10-25 | task-report | 0 | none | keep | Task report |
| `docs/engineering/task-problems-16-report.md` | 41 | # Resolution Report: 16 IDE Problems | 2026-10-25 | task-report | 0 | none | keep | Task report (untracked) |
| `docs/security/authentication.md` | 215 | # Authentication Security | 2026-10-12 | living-doc | 0 | none | keep | Auth security design |
| `mobile/README.md` | 122 | # test_p1 (mobile) | 2026-10-15 | living-doc | 0 | none | keep | Mobile project README |
| `mobile/docs/engineering/mobile/dev-setup.md` | 105 | # Development setup | 2026-10-07 | living-doc | 0 | none | [unclear] | Possible duplicate of docs/engineering/mobile/dev-setup.md |
| `mobile/ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md` | 5 | # Launch Screen Assets | 2026-10-05 | scratch | 0 | none | keep | iOS launch image README |
| `README.md` | 38 | # Test-P1 | 2026-10-05 | living-doc | 0 | none | keep | Project root README |
| `task-devices-to-profile-report.md` | 17 | # Device status moved to Profile | 2026-10-24 | task-report | 0 | none | move | Task report at root — belongs in docs/engineering/mobile/ |

### B2. Name collisions and near-duplicates

| File 1 | File 2 | Status | Newer | Content differs? | Notes |
|---|---|---|---|---|---|
| `docs/engineering/mobile/task-f03-report.md` | `mobile/docs/engineering/mobile/task-f03-report.md` | Renamed (git shows `R`) | docs/... version | No | Git rename: mobile/docs/ → docs/engineering/mobile/ |
| `docs/engineering/mobile/task-f05-report.md` | `mobile/docs/engineering/mobile/task-f05-report.md` | Renamed (git shows `R`) | docs/... version | No | Git rename: mobile/docs/ → docs/engineering/mobile/ |
| `docs/engineering/mobile/task-profile-cleanup-report.md` | `mobile/docs/engineering/mobile/task-profile-cleanup-report.md` | Renamed (git shows `R`) | docs/... version | No | Git rename: mobile/docs/ → docs/engineering/mobile/ |

No same-file-name collisions found across different folders. No near-duplicate titles identified from first-line scan.

### B3. Unclear names (task-coded or opaque)

| File | Why unclear | Suggested clearer name |
|---|---|---|
| `docs/engineering/mobile/task-f11-report.md` | "f11" is a task code, not descriptive | `mobile-sync-duplicate-history-fix.md` |
| `docs/engineering/mobile/task-m3-report.md` | "m3" is a milestone code | `mobile-connected-devices-verification.md` |
| `docs/engineering/mobile/task-m1-health-bridge-report.md` | "m1" is a module code | `mobile-health-platform-bridge.md` |
| `docs/engineering/mobile/task-p1-report.md` | "p1" is opaque | `mobile-reports-button-label-shorten.md` |
| `docs/engineering/mobile/task-f08-report.md` | "f08" is a task code | `mobile-ai-chat-screen.md` |
| `docs/engineering/mobile/task-f06-report.md` | "f06" is a task code | `mobile-device-registry-ui.md` |
| `docs/engineering/mobile/task-f03-report.md` | "f03" is a task code | `mobile-authentication-flow.md` |
| `docs/engineering/mobile/task-f05-report.md` | "f05" is a task code | `mobile-local-health-records.md` |
| `docs/engineering/mobile/task-f02-report.md` | "f02" is a task code | `mobile-api-client-token-storage.md` |
| `docs/engineering/mobile/task-f01-report.md` | "f01" is a task code | `mobile-app-skeleton-dark-theme.md` |
| `docs/engineering/mobile/task-f10-report.md` | "f10" is a task code | `mobile-branding-release-signing.md` |
| `docs/engineering/mobile/task-f00-report.md` | "f00" is a task code | `mobile-flutter-project-rules.md` |
| `docs/engineering/mobile/task-report-delete-persist-report.md` | "F09" code embedded in title | `mobile-report-delete-persistence.md` |
| `docs/engineering/mobile/task-report-delete-report.md` | Generic "Report — delete" | `mobile-report-delete-long-press.md` |
| `docs/engineering/mobile/task-report-options-fix-report.md` | Generic "Report type options" | `mobile-report-options-tappable-fix.md` |
| `docs/engineering/mobile/task-report-request-buttons.md` | Generic "equal width buttons" | `mobile-report-sheet-buttons-equal-width.md` |
| `docs/engineering/mobile/task-screen-repair-report.md` | "Screen Repair" is vague | `mobile-home-screen-repair.md` |
| `docs/engineering/mobile/task-spo2-chart-max-report.md` | Metric-specific fix | `mobile-spo2-chart-axis-max-fix.md` |
| `docs/engineering/mobile/task-home-device-remove-report.md` | Action without context | `mobile-home-device-entry-removal.md` |
| `docs/engineering/mobile/task-remove-resting-heart-rate-report.md` | Action without context | `mobile-remove-resting-heart-rate.md` |
| `docs/engineering/mobile/task-light-mode-fixes.md` | No specificity | `mobile-light-mode-color-fixes.md` |

### B5. Stale docs (describe files/folders/behaviors that no longer exist)

| Doc | Stale claim (quote) | What repository actually contains |
|---|---|---|
| `docs/design/DESIGN.md` | Entire document describes "Skylearn" — "a design system for kids' edtech platforms, K-8 learning apps" | Repository is Test-P1, a health-monitoring app (Farsi, RTL, Jalali dates). No kids' edtech UI exists. |
| `task-devices-to-profile-report.md` | References `mobile/lib/features/home/home_screen.dart` — "removed `SyncStatusCard` usage/import" | `mobile/lib/features/home/home_screen.dart` does not exist in tracked files (deleted). Home screen structure has changed. |
| `mobile/docs/engineering/mobile/dev-setup.md` | Possible duplicate of `docs/engineering/mobile/dev-setup.md` with different content (73 vs 105 lines) | Two dev-setup docs exist with potentially conflicting instructions. |

### B6. Docs that describe the current system accurately

- `docs/api/mobile-contract.md` — matches the frozen backend contract (all 34 operations implemented)
- `docs/api/auth.md`, `docs/api/profile.md`, `docs/api/health.md`, `docs/api/sync.md`, `docs/api/analytics.md`, `docs/api/ai.md`, `docs/api/reports.md` — match implemented endpoints
- `docs/domain/overview.md`, `docs/domain/health-data.md` — match the SQLAlchemy models and Alembic migrations
- `docs/adr/ADR-0001` through `ADR-0010` — match implemented architecture decisions
- `docs/engineering/backend-freeze.md` — backend is frozen for v1

---

## Section C — Backend Code Inventory (backend/)

### C1. Tree of backend/app with line count of every module

Raw data: `docs/cleanup/raw/01c-backend-app-tree.txt`

| Module | Lines |
|---|---|
| app/api/__init__.py | 1 |
| app/api/ai.py | 147 |
| app/api/analytics.py | 125 |
| app/api/auth.py | 149 |
| app/api/deps.py | 59 |
| app/api/devices.py | 178 |
| app/api/health.py | 33 |
| app/api/profile.py | 78 |
| app/api/records.py | 140 |
| app/api/reports.py | 93 |
| app/api/sync.py | 98 |
| app/api/v1.py | 62 |
| app/core/__init__.py | 1 |
| app/core/config.py | 67 |

### C2. Layering analysis

**Layers present:** api, services, repositories, models, schemas, core, db

**Intended direction:** api → services → repositories → models

| Layer | Imports | Direction correct? |
|---|---|---|
| api | core, db, schemas, services, api.deps | Yes |
| services | core, models, repositories, schemas, services | Yes |
| repositories | models | Yes |
| models | db, models | Yes |
| schemas | schemas | Yes |
| core | (stdlib only) | Yes |
| db | (sqlalchemy only) | Yes |

**Layering violations:** None found.

- No api file imports a repository or model directly (all go through services).

### C3. Long functions and large files (AST analysis, temp script: `$env:TEMP\ast_analyze.py`)

**Files over 400 lines (15 total):**
| File | Lines |
|---|---|
| `tests/test_ai_a9.py` | 1,202 |
| `tests/contract_examples.py` | 1,055 |
| `tests/test_analytics_api_a8.py` | 835 |
| `app/services/ai_service.py` | 760 |
| `app/services/readiness.py` | 602 |
| `tests/test_sync_a7.py` | 524 |
| `tests/test_devices_a10.py` | 520 |
| `tests/test_health_records_a6.py` | 519 |
| `tests/test_reports_a10.py` | 505 |
| `tests/test_profile_a5.py` | 476 |
| `app/services/auth_service.py` | 471 |
| `app/services/sync_service.py` | 460 |

### C4. Dead code candidates

**Modules not imported by any other module (and not entry points):**

Note: alembic version files are loaded dynamically by Alembic (not via `import`), test files are run by pytest (not imported), `__init__.py` files are package markers. These are expected. The notable candidates for review:

| Module | Status | Reason |
|---|---|---|
| `app/services/ai_providers/http_provider.py` | to verify | AI provider — check if used by factory |
| `app/services/analytics_config.py` | to verify | Imported as `analytics_config as cfg` (module-level import may not be captured by AST) |
| `check_alembic.py` | certain | Root-level script, not imported |
| `check_db.py` | certain | Root-level script, not imported |

All other unimported modules are alembic version files (loaded dynamically by Alembic), `__init__.py` files (package markers), or test files (run by pytest). These are expected.

**Commented-out code blocks (3+ consecutive commented lines that look like code):**

| File | Line | Count | Certainty |
|---|---|---|---|
| `alembic/env.py` | 17 | 3 | certain |
| `alembic/versions/a8b7c6d5e4f3_a8_readiness_snapshot_metadata.py` | 18 | 6 | certain |
| `alembic/versions/b1c2d3e4f5a6_b1_device_kind_brand_data_platform.py` | 21 | 3 | certain |
| `alembic/versions/b52d0e4f6a78_a5_profile_data.py` | 16 | 3 | certain |
| `alembic/versions/c73afa41d209_a6_health_source_seed.py` | 17 | 4 | certain |
| `app/api/v1.py` | 9 | 4 | certain |

### C5. Smells

| Smell | Count | Details |
|---|---|---|
| `print()` calls in app code | 4 | All in root-level scripts: `check_alembic.py` (3), `check_db.py` (1). None in `app/` source. |
| bare `except:` | 0 | None found. |
| TODO/FIXME/HACK comments | 0 | None found. |
| Hard-coded URLs (non-localhost) | 5 | `app/core/config.py:54` (google_issuer), `app/core/config.py:57` (apple_issuer), `app/services/ai_providers/anthropic.py:14` (DEFAULT_BASE_URL), `app/services/ai_providers/openai_compatible.py:90` (test example URL), `tests/test_auth_social_a4.py:128` (test evil issuer) |
| Duplicated string literals (3+ files) | 283 | Most are common API field names (`email`, `error`, `name`, `password`, `user_id`, etc.) — expected in an API codebase. No suspicious secret-like duplicates. |
| Mutable default arguments | 0 | None found. |

### C6. Tests

| Test file | Tests | Feature covered |
|---|---|---|
| `tests/test_ai_a9.py` | 104 | AI chat, analysis, context, provider seam |
| `tests/test_analytics_api_a8.py` | 43 | Analytics API endpoints |
| `tests/test_analytics_math_a8.py` | 31 | Analytics math engine |
| `tests/test_auth_a4.py` | 22 | Authentication core |
| `tests/test_auth_otp_a4.py` | 9 | OTP delivery |
| `tests/test_auth_otp_dev_logging.py` | 2 | OTP dev logging |
| `tests/test_auth_ratelimit_a4.py` | 10 | Rate limiting |
| `tests/test_auth_social_a4.py` | 16 | Social sign-in |
| `tests/test_contracts_a3.py` | 181 | API contract examples |
| `tests/test_devices_a10.py` | 28 | Device registration |
| `tests/test_domain_a2_part1.py` | 9 | Domain model part 1 |
| `tests/test_domain_a2_part2.py` | 5 | Domain model part 2 |
| `tests/test_errors_a3.py` | 10 | Error envelope |
| `tests/test_health.py` | 3 | Health check |
| `tests/test_health_records_a6.py` | 36 | Health records CRUD |
| `tests/test_openapi_a3.py` | 9 | OpenAPI spec |
| `tests/test_profile_a5.py` | 39 | Profile API |
| `tests/test_readiness_a8.py` | 20 | Readiness computation |
| `tests/test_reports_a10.py` | 24 | Reports generation |
| `tests/test_sync_a7.py` | 24 | Synchronization |


### C7. Dependencies: requirements*.txt vs actual imports

**Packages in requirements.txt / requirements-dev.txt:**
`alembic`, `fastapi`, `httpx`, `pydantic`, `pydantic-settings`, `pytest`, `ruff`, `sqlalchemy`, `uvicorn`

**Packages actually imported in app/ code:**
`fastapi`, `httpx`, `pydantic`, `pydantic_settings`, `sqlalchemy`, `starlette` (transitive), plus stdlib

**In requirements but not imported in app code:**
| Package | Reason |
|---|---|
| `alembic` | Used via CLI (`alembic upgrade head`), not imported in Python |
| `pytest` | Test dependency, not imported in app code |
| `ruff` | Linting tool, not imported in Python |
| `uvicorn` | Used via CLI (`uvicorn app.main:app`), not imported in Python |
| `pydantic-settings` | Imported as `pydantic_settings` (underscore naming) — not a real gap |


### C8. Config: settings loading and environment variables

**How settings are loaded:**
- `app/core/config.py` uses `pydantic_settings.BaseSettings` with `env_file=".env"`, `extra="ignore"`
- `get_settings()` is cached with `lru_cache`
- Default values provided for all fields; `.env` can override

**Environment variables used in code (26 total):**

| Variable | Default | In .env.example? |
|---|---|---|
| APP_NAME | "Test-P1" | Yes |
| APP_ENV | "development" | Yes |
| APP_VERSION | "0.1.0" | No |
| API_V1_PREFIX | "/api/v1" | Yes |
| DATABASE_URL | "sqlite:///./testp1.db" | Yes |
| LOG_LEVEL | "INFO" | Yes |
| SECRET_KEY | "dev-only-secret-key-change-in-production" | No |
| ACCESS_TOKEN_TTL | 900 | No |
| REFRESH_TOKEN_TTL | 2592000 | No |
| OTP_DELIVERY_BACKEND | "memory" | No |

### C9. Migrations: Alembic revisions

**Revisions in order (oldest → newest):**
| Revision | Description |
|---|---|
| `d67dc254f790` | a2 canonical domain model |
| `a41c9f3d5e67` | a4 auth behavior columns |
| `b52d0e4f6a78` | a5 profile data columns |
| `c73afa41d209` | a6 health source seed data |

---

## Section D — Mobile Code Inventory (mobile/)

### D1. Tree of mobile/lib with line count per file

Raw data: `docs/cleanup/raw/01d-mobile-lib-tree.txt`

**20 largest files:**
1. `lib/l10n/gen/app_localizations.dart` — 2,678 (generated)
2. `lib/l10n/gen/app_localizations_fa.dart` — 1,376 (generated)
3. `lib/core/network/sync_dtos.dart` — 705
4. `lib/features/ai/ai_screen.dart` — 580
5. `lib/features/insights/insights_screen.dart` — 541
6. `lib/core/features/sync/sync_engine.dart` — 517
7. `lib/features/records/manual_entry_screen.dart` — 490
8. `lib/features/records/data/health_record_repository.dart` — 480
9. `lib/features/home/domain/metric_ranges.dart` — 410
10. `lib/features/profile/connected_devices_screen.dart` — 410
11. `lib/features/onboarding/onboarding_screen.dart` — 402
12. `lib/core/features/analytics/analytics_dtos.dart` — 406
13. `lib/features/auth/auth_controller.dart` — 391
14. `lib/features/records/records_list_screen.dart` — 398
15. `lib/features/profile/profile_screen.dart` — 352
16. `lib/core/features/connected_devices/connected_devices_controller.dart` — 305
17. `lib/features/onboarding/onboarding_controller.dart` — 304
18. `lib/features/profile/profile_edit_screen.dart` — 319

### D2. Structure analysis: lib/ folders and features split

**Folders under lib/ and their roles:**

| Folder | Role |
|---|---|
| `lib/app/` | App entry, shell, constants, router (4 files) |
| `lib/core/` | Core infrastructure: database, errors, features, network, theme, utils (61 files) |
| `lib/core/features/` | Cross-cutting feature modules: ai, analytics, connected_devices, devices, health, reports, sync (43 files) |
| `lib/core/network/` | API client, DTOs, auth, profile, sync DTOs, token store (9 files) |
| `lib/core/theme/` | Theme controller and store (2 files) |
| `lib/core/utils/` | Jalali dates, Persian numbers, date picker (3 files) |
| `lib/design_system/` | UI components, theme tokens, gallery (12 files) |
| `lib/features/` | App features: ai, auth, dev_gallery, dev_server_check, home, insights, onboarding, profile, records, reports (64 files) |
| `lib/l10n/` | Localization: gen (generated), l10n.dart (4 files) |

**lib/features/* vs lib/core/features/* split:**

Features in `lib/features/` (app-facing, UI-oriented):
- ai, auth, dev_gallery, dev_server_check, home, insights, onboarding, profile, records, reports


### D3. Naming smells

| File | Issue | Proposed better name |
|---|---|---|
| `lib/core/features/health/health_aggregation_b.dart` | _b suffix (part 2 of aggregation) | `health_aggregation_hourly.dart` |
| `lib/core/features/health/health_aggregation_c.dart` | _c suffix (part 3 of aggregation) | `health_aggregation_sleep_bp.dart` |
| `lib/core/features/health/health_import_service_impl.dart` | _impl suffix | `health_import_service.dart` (merge with interface) |
| `lib/core/features/health/platform_health_bridge_impl.dart` | _impl suffix | `health_platform_bridge.dart` |
| `lib/core/features/health/health_package_bridge_impl.dart` | _impl suffix | `health_package_bridge.dart` |
| `lib/core/network/sync_dtos.dart` | 705 lines, DTOs only | `sync_dto_models.dart` (already clear) |
| `lib/features/ai/ai_screen.dart` | 580 lines, screen + logic | `ai_chat_screen.dart` |

**Files whose name doesn't match the main class:** None found — class names match file names.

### D4. Layering: screens/widgets calling Dio/database/repositories directly

**Screens/widgets calling data sources directly (not through controller/provider):**
Need to scan for direct Dio, database, or repository calls in UI files. NOT MEASURED — requires detailed AST scan of all Dart files.

**Repositories that import widgets:** None found — repositories are in `lib/core/features/*/` and `lib/features/*/data/`, they import models and DTOs, not widgets.

### D5. Duplicates

**Duplicate device layers:**
- `lib/core/features/devices/` (device_store.dart, devices_controller.dart, devices_repository.dart, device_status.dart) — core device layer
- `lib/features/profile/connected_devices_screen.dart` — UI references connected devices
- `lib/core/features/connected_devices/` (connected_devices_controller.dart, connected_devices_repository.dart, connected_devices_state.dart) — connected devices layer
These are related but not exact duplicates — one is device registry, one is connected device status.

**Duplicate status enums:** NOT MEASURED — requires scanning all Dart files for enum definitions.

### D6. Unused files

**Dart files never imported by other files (not main.dart):** NOT MEASURED — requires import graph analysis.

**Unused l10n keys:** NOT MEASURED — requires searching ARB keys in Dart code.

**Unused assets:** `mobile/assets/branding/` (3 png files), `mobile/assets/fonts/` (3 ttf files) — referenced in pubspec.yaml, usage in code NOT MEASURED.


---

## Section E — Tooling and Project Health

### E1. Tooling configuration

| Tool | Config file | What exists | What's missing |
|---|---|---|---|
| Dart analyzer | `mobile/analysis_options.yaml` | Includes `flutter_lints/flutter.yaml`, excludes build/android/ios | No custom lint rules enabled, no strict mode |
| Python linter | `backend/pyproject.toml` | Ruff: line-length=100, select E/F/I/UP, per-file ignores for alembic | No pre-commit hook |
| Python tests | `backend/pyproject.toml` | pytest with testpaths=["tests"], addopts="-q" | No coverage threshold |
| Flutter deps | `mobile/pubspec.yaml` | Dependencies, dev_dependencies, assets, fonts, l10n gen, icons, splash | None |
| CI | None | No `.github/`, no Makefile, no scripts/ | **No CI pipeline, no one-command check, no pre-commit, no CONTRIBUTING** |
| Scripts | `scripts/` directory | Empty directory | No helper scripts |

### E2. Newcomer setup steps

**Backend:**
1. `cd backend`
2. `py -3.13 -m venv .venv` then `.\.venv\Scripts\Activate.ps1`
3. `pip install -r requirements-dev.txt`
4. `Copy-Item .env.example .env` (optional)
5. `uvicorn app.main:app --reload --port 8000`
6. Verify: `GET http://127.0.0.1:8000/api/v1/health`
7. Run tests: `pytest`
8. Run lint: `ruff check .` and `ruff format --check .`

**Mobile:**
1. Install Flutter 3.47.6 (stable), Dart 3.13.5

---

## Section G — Ranked Problem List (Top 20)

| # | Problem | Evidence | Impact | Fix risk | Phase |
|---|---|---|---|---|---|
| 1 | `flutter build apk --debug` (default form) fails | `Error when reading '/main.dart'` — baseline Phase 0 | high | medium | 2 |
| 2 | `docs/design/DESIGN.md` describes unrelated "Skylearn" project | First line: "# Skylearn" — kids' edtech design system | high | low | 3 |
| 3 | Root `alembic.ini` is byte-identical duplicate of `backend/alembic.ini` | Same SHA256 hash | medium | low | 4 |
| 4 | `task-devices-to-profile-report.md` at repository root | Task report file at root level, not in docs/ | medium | low | 4 |
| 5 | `.env.example` incomplete — 21 of 26 config variables missing | Only 5 of 26 vars in .env.example | medium | medium | 5 |
| 6 | `SECRET_KEY` hard-coded dev default in config.py | `"dev-only-secret-key-change-in-production"` | high | high | 5 |
| 7 | 15 backend files over 400 lines; `ai_service.py` at 760 lines | AST analysis: 7 files over 400 lines in app/ | medium | high | 6 |
| 8 | 16 functions over 60 lines; `upgrade()` migration at 219 lines | AST analysis | medium | high | 6 |
| 9 | 21 commented-out code blocks across backend | AST scan found blocks in alembic, app/services, app/api | low | low | 7 |
| 10 | Mobile/Flutter layer split: features in both `lib/features/` and `lib/core/features/` | `ai`, `reports` exist in both locations | medium | high | 7 |
| 11 | `_b`, `_c`, `_impl` suffixes in mobile health files | `health_aggregation_b.dart`, `health_aggregation_c.dart`, `*_impl.dart` | low | medium | 7 |
| 12 | Test files use task-coded names, not feature names | `test_ai_a9.py`, `test_domain_a2_part1.py` etc. | low | medium | 8 |
| 13 | No CI pipeline, no pre-commit, no CONTRIBUTING | `.github/`, `Makefile`, `scripts/` all empty or missing | high | medium | 9 |
| 14 | `mobile/analysis_options.yaml` has no custom lint rules | Only `flutter_lints/flutter.yaml` included | low | low | 9 |
| 15 | Generated l10n files tracked but no documented policy | `app_localizations.dart` (2,678 lines) tracked, no policy | low | low | 9 |
| 16 | `alembic/versions/` has 7 migrations including untracked-looking `b1c2d3e4f5a6` | Migration `b1` (device kind, brand, data platform) appears post-snapshot | medium | high | 10 |
| 17 | `check_alembic.py` and `check_db.py` are root-level scripts not in any folder | Not imported by any module | low | low | 11 |
| 18 | Backend `ruff format --check` flags 2 files | `check_alembic.py`, `check_db.py` would be reformatted | low | low | 11 |
| 19 | `mobile/analyze_output.txt` is untracked junk artifact | 47KB Flutter analyze output | low | low | 12 |
| 20 | Mobile `pubspec.yaml` references `flutter_markdown_plus` as discontinued workaround | F09 comment says `flutter_markdown` is discontinued | low | low | 12 |

### Questions for the owner

1. Should `docs/design/DESIGN.md` (Skylearn kids' edtech design system) be deleted, moved, or kept? It appears to be from a different project entirely.
2. Should the root `alembic.ini` duplicate be deleted, or is it intentionally kept as a fallback?
3. Should `SECRET_KEY` and other dev-default secrets be removed from code and required via environment variables only?
4. What is the intended mobile layer structure — should `lib/core/features/` and `lib/features/` be unified, or is the split intentional?
5. Should `_b`, `_c`, `_impl` suffixed files be renamed and merged?
6. Should generated l10n files be excluded from git with a documented regeneration policy?
7. Is there a CI/CD target platform (GitHub Actions, Azure DevOps, etc.) that should be set up?
8. What is the status of the `b1c2d3e4f5a6` migration (device kind, brand, data platform) — is it part of v1 or a post-v1 addition?

2. Install Android SDK 36.0.0 + build-tools 36.0.0 (manually from Tencent mirror due to network restrictions)
3. Set `PUB_HOSTED_URL=https://pub.flutter-io.cn` and `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`
4. Use Psiphon or similar VPN (network in Iran blocks pub.dev, dl.google.com)
5. `cd mobile`
6. `flutter pub get`
7. `flutter run -d <device-id>`
8. Build: `flutter build apk --debug -t lib/main.dart` (default form fails — see E3)

**Steps missing/contradicted:**
- Root README mentions `docs/engineering/backend-freeze.md` which exists
- Root README says "backend is frozen for v1" — confirmed by `docs/engineering/backend-freeze.md`
- Mobile README mentions `flutter build apk --debug` which FAILS (must use `-t lib/main.dart`)
- Mobile README references device ID `R5CX52MAB4V` which is specific to one developer's phone
- `docs/engineering/mobile/dev-setup.md` describes Iran-specific network workarounds (Psiphon, Tencent mirrors) that won't apply to most developers

### E3. Build check command

- `flutter build apk --debug` (default form): **FAILS** with `Error: Error when reading '/main.dart': The system cannot find the file specified`
- `flutter build apk --debug -t lib/main.dart`: Required form — not yet tested in this phase

**Unused dependencies in pubspec.yaml:** NOT MEASURED — requires comparing pubspec dependencies against Dart imports.

### D7. Smells

| Smell | Count | Details |
|---|---|---|
| `// ignore` comments | NOT MEASURED | Requires scanning all Dart files |
| TODO/FIXME comments | NOT MEASURED | Requires scanning all Dart files |
| print()/debugPrint() calls | NOT MEASURED | Requires scanning all Dart files |
| Commented-out code blocks | NOT MEASURED | Requires scanning all Dart files |
| Hard-coded Farsi strings in widgets | NOT MEASURED | Requires checking widgets for literal Farsi text |
| Hard-coded colors bypassing theme | NOT MEASURED | Requires checking for Color() literals |
| Magic numbers for sizes (3+ repeats) | NOT MEASURED | Requires scanning for repeated numeric literals |

### D8. Tests

Mobile test files (from git ls-files): app_test.dart, records_local_test.dart, records_screens_test.dart, router_redirect_test.dart, devices_repository_test.dart, home_device_remove_test.dart, plus AI-related tests (ai_chat_test.dart, ai_repository_test.dart, ai_screens_test.dart) and others.

**Total mobile tests:** 344 passed (from Phase 0 baseline).

**Test naming vs lib structure:** Test files don't follow a strict mapping to lib files (e.g. `records_screens_test.dart` vs `records_list_screen.dart`). Developers can generally find tests but naming is inconsistent.

**Test files testing code that no longer exists:** `mobile/lib/features/home/devices_screen.dart` was deleted — `records_screens_test.dart` or other tests might reference it. NOT MEASURED.

### D9. Analyzer

From Phase 0 baseline: `flutter analyze` reported "No issues found! (ran in 4.1s)" — 0 errors, 0 warnings, 0 infos.

### D10. Generated code

**Generated l10n files:**
- `lib/l10n/gen/app_localizations.dart` — 2,678 lines (generated by `flutter gen-l10n`)
- `lib/l10n/gen/app_localizations_fa.dart` — 1,376 lines (generated)
Both are tracked in git.

**Project policy on generated files:** No explicit policy found in README or docs. The `.gitignore` does NOT exclude `lib/l10n/gen/`, so generated files are tracked. This is consistent (they're tracked) but undocumented.

Features in `lib/core/features/` (infrastructure, service-oriented):
- ai, analytics, connected_devices, devices, health, reports, sync

**Features that exist in both places:**
- `ai` — `lib/features/ai/` (UI: controller, screen) + `lib/core/features/ai/` (DTOs, providers, repository)
- `reports` — `lib/features/reports/` (UI: forms, screens, controllers) + `lib/core/features/reports/` (DTOs, cache, repository)

**Features whose code is spread across multiple places:**
- `health` — UI in `lib/features/` doesn't have a health folder; health logic is entirely in `lib/core/features/health/` (13 files) plus `lib/features/home/` uses health data via cards
- `devices` — `lib/core/features/devices/` (repository, controller, store) + `lib/features/profile/connected_devices_screen.dart` references devices
- `sync` — `lib/core/features/sync/` (engine, controller, repository) + `lib/features/home/sync_status_card.dart` references sync

**Why the split exists:** `lib/core/features/` contains infrastructure/service-layer features that are shared across multiple app features. `lib/features/` contains user-facing feature modules with UI. The split follows a clean architecture where core features are reusable services and app features are UI compositions.

19. `lib/core/network/api_client.dart` — 325
20. `lib/features/reports/reports_controller.dart` — 248

**Files above 400 lines:** 12 files (including 2 generated l10n files)

Full per-file table saved to `docs/cleanup/raw/01d-mobile-lib-tree.txt`.
| `72ffbe210b19` | a7 sync batches and client record id |
| `a8b7c6d5e4f3` | a8 readiness snapshot metadata |
| `b1c2d3e4f5a6` | b1 device kind, brand, data platform, status and last import (HEAD) |

**Single head:** Yes — `b1c2d3e4f5a6` is the only head.

**Current database state:** `b1c2d3e4f5a6 (head)` — up to date.

**Untracked migration files:** None — all 7 migration files are tracked.

**alembic.ini duplicate:** Yes — `alembic.ini` at repository root is byte-identical to `backend/alembic.ini` (same SHA256). The root copy is a stray duplicate.

| OTP_TTL_SECONDS | 300 | No |
| OTP_MAX_ATTEMPTS | 5 | No |
| OTP_RESEND_COOLDOWN_SECONDS | 60 | No |
| OTP_RESEND_MAX_PER_HOUR | 5 | No |
| OTP_VERIFY_MAX_PER_HOUR | 20 | No |
| LOGIN_MAX_ATTEMPTS | 10 | No |
| LOGIN_WINDOW_SECONDS | 900 | No |
| SIGNUP_MAX_PER_HOUR | 5 | No |
| AI_PROVIDER | "" | No |
| AI_PROVIDER_MODEL | None | No |
| AI_PROVIDER_BASE_URL | None | No |
| AI_PROVIDER_API_KEY | None | No |
| AI_PROVIDER_TIMEOUT_SECONDS | 30 | No |
| GOOGLE_CLIENT_ID | "dev-google-client-id" | No |
| GOOGLE_ISSUER | "https://accounts.google.com" | No |
| GOOGLE_DEV_TOKEN_SECRET | "dev-google-token-secret" | No |
| APPLE_CLIENT_ID | "dev-apple-client-id" | No |
| APPLE_ISSUER | "https://appleid.apple.com" | No |
| APPLE_DEV_TOKEN_SECRET | "dev-apple-token-secret" | No |

**Variables in code but missing from .env.example:** 21 variables (all except APP_NAME, APP_ENV, API_V1_PREFIX, DATABASE_URL, LOG_LEVEL)

**Variables in .env.example but not in code:** None

**Security concerns:**
- `SECRET_KEY` has hard-coded dev default ("dev-only-secret-key-change-in-production")
- `GOOGLE_DEV_TOKEN_SECRET` and `APPLE_DEV_TOKEN_SECRET` have hard-coded dev values
- `.env.example` is incomplete — a new developer copying it would get dev defaults for security-critical settings

**Imported but not in requirements:**
| Package | Reason |
|---|---|
| `starlette` | Transitive dependency of FastAPI, not directly listed |
| `pydantic_settings` | Listed as `pydantic-settings` (hyphen vs underscore) |

**Conclusion:** No missing dependencies. `starlette` is a transitive dependency that could be added explicitly for clarity.

**Total: 625 tests across 23 test files**

**Naming pattern:** Task-coded names (test_ai_a9.py, test_auth_a4.py, test_domain_a2_part1.py, etc.) — tests are named after the task they implement, not the feature they cover. Proposed feature-based names: e.g. `test_authentication.py`, `test_health_records.py`, `test_profile.py`, `test_sync.py`, `test_analytics.py`, `test_ai.py`, `test_reports.py`, `test_devices.py`, `test_readiness.py`.

**Slow tests (--durations=10):** All under 1 second. Slowest: `test_login_limit_is_per_identifier` (0.61s), `test_successful_login_resets_the_attempt_window` (0.61s), `test_login_is_rate_limited_after_the_configured_attempts` (0.61s). No slow tests.

**Tests with no assertions:** Not measurable statically — would require AST inspection of each test body. Marked NOT MEASURED.

**Tests for code that no longer exists:** None — all test files correspond to existing source modules.


| `app/models/health.py` | 100 | 3 | certain |
| `app/repositories/health_source_repository.py` | 8 | 3 | certain |
| `app/schemas/profile.py` | 23 | 3 | certain |
| `app/services/ai_contract.py` | 227 | 3 | certain |
| `app/services/ai_service.py` | 548 | 3 | certain |
| `app/services/auth_service.py` | 187 | 5 | certain |
| `app/services/device_service.py` | 136 | 3 | certain |
| `app/services/health_record_service.py` | 35 | 3 | certain |
| `app/services/readiness.py` | 333 | 3 | certain |
| `tests/test_openapi_a3.py` | 59 | 5 | certain |
| `tests/test_openapi_a3.py` | 155 | 3 | certain |
| `tests/test_openapi_a3.py` | 169 | 3 | certain |
| `tests/test_openapi_a3.py` | 220 | 3 | certain |
| `tests/test_readiness_a8.py` | 34 | 3 | certain |
| `tests/test_sync_a7.py` | 389 | 3 | certain |

Total: 21 commented-out code blocks.

**Functions defined but never referenced:** Not measurable with static analysis alone (would require runtime call graph). Marked NOT MEASURED.

| `app/services/analytics_service.py` | 444 |
| `app/services/report_service.py` | 428 |
| `app/schemas/ai.py` | 418 |

**Functions/methods over 60 lines (top 15):**
| File:line | Function | Lines |
|---|---|---|
| `alembic/versions/d67dc254f790_a2_canonical_domain_model.py:17` | `upgrade` | 219 |
| `app/services/sync_service.py:249` | `SyncService.upload` | 122 |
| `app/services/ai_service.py:493` | `_records_context` | 108 |
| `app/services/report_service.py:207` | `_payload_sections` | 102 |
| `app/services/ai_service.py:673` | `_readiness_context` | 88 |
| `app/services/device_service.py:109` | `DeviceService.register` | 85 |
| `app/services/health_record_service.py:104` | `HealthRecordService.create_record` | 81 |
| `app/services/readiness.py:307` | `compute_readiness` | 77 |
| `app/services/ai_service.py:273` | `AiService.analysis` | 70 |
| `app/services/auth_service.py:133` | `issue_otp` | 70 |
| `tests/test_analytics_api_a8.py:93` | `_readiness_dataset` | 70 |
| `app/services/auth_service.py:403` | `social_login` | 69 |
| `app/services/ai_service.py:603` | `_metric_facts` | 68 |
| `app/services/ai_service.py:207` | `AiService.prepare_context` | 63 |
| `app/services/readiness.py:142` | `_baseline_component` | 62 |

Total functions over 60 lines: 16
Total files over 400 lines: 15

- No service imports from api.
- No repository imports from api or services.
- No model imports from services, api, repositories, or schemas.
- No schema imports from outside the schemas layer.

Cross-layer imports observed (all in correct direction):
- `app/api/*.py` → `app/services/*` (e.g. `AiService`, `AnalyticsService`, `AuthService`, `DeviceService`, `HealthRecordService`, `profile_service`)
- `app/api/*.py` → `app/core/errors.py`, `app/core/security.py`, `app/core/config.py`
- `app/api/*.py` → `app/db/session.py`
- `app/services/*` → `app/repositories/*` (e.g. `HealthRecordRepository`, `DeviceRepository`, `SyncStateRepository`)
- `app/services/*` → `app/models/*` (e.g. `HealthRecord`, `User`, `UserProfile`, `Device`)
- `app/services/*` → `app/schemas/*` (e.g. `HealthRecordRead`, `ProfileRead`, `ReportRead`)
- `app/repositories/*` → `app/models/*` (e.g. `HealthRecord`, `User`, `Device`, `SyncState`)

| app/core/errors.py | 172 |
| app/core/middleware.py | 29 |
| app/core/rate_limit.py | 55 |
| app/core/security.py | 161 |
| app/db/__init__.py | 1 |
| app/db/base.py | 5 |
| app/db/session.py | 24 |
| app/models/__init__.py | 47 |
| app/models/common.py | 29 |
| app/models/derived.py | 102 |
| app/models/health.py | 192 |
| app/models/user.py | 136 |
| app/repositories/__init__.py | 23 |
| app/repositories/conversation_repository.py | 82 |
| app/repositories/device_repository.py | 35 |
| app/repositories/health_record_repository.py | 195 |
| app/repositories/health_source_repository.py | 36 |
| app/repositories/insight_repository.py | 43 |
| app/repositories/readiness_result_repository.py | 48 |
| app/repositories/report_repository.py | 71 |
| app/repositories/sync_batch_repository.py | 30 |
| app/repositories/sync_state_repository.py | 55 |
| app/repositories/user_repository.py | 37 |
| app/schemas/__init__.py | 1 |
| app/schemas/ai.py | 418 |
| app/schemas/analytics.py | 278 |
| app/schemas/auth.py | 127 |
| app/schemas/common.py | 24 |
| app/schemas/device.py | 106 |
| app/schemas/health.py | 18 |
| app/schemas/health_record.py | 178 |
| app/schemas/profile.py | 154 |
| app/schemas/report.py | 59 |
| app/schemas/sync.py | 133 |
| app/services/__init__.py | 15 |
| app/services/ai_contract.py | 356 |
| app/services/ai_providers/anthropic.py | 85 |
| app/services/ai_providers/base.py | 74 |
| app/services/ai_providers/factory.py | 49 |
| app/services/ai_providers/fake.py | 36 |
| app/services/ai_providers/http_provider.py | 78 |
| app/services/ai_providers/openai_compatible.py | 92 |
| app/services/ai_service.py | 760 |
| app/services/analytics_config.py | 180 |
| app/services/analytics_math.py | 388 |
| app/services/analytics_service.py | 444 |
| app/services/auth_service.py | 471 |
| app/services/device_service.py | 300 |
| app/services/health_record_service.py | 268 |
| app/services/otp_providers.py | 103 |
| app/services/profile_service.py | 137 |
| app/services/readiness.py | 602 |
| app/services/report_service.py | 428 |
| app/services/social_providers.py | 165 |
| app/services/sync_service.py | 460 |

**15 largest files:**
1. `app/services/ai_service.py` — 760
2. `app/services/readiness.py` — 602
3. `app/services/auth_service.py` — 471
4. `app/services/sync_service.py` — 460
5. `app/services/analytics_service.py` — 444
6. `app/services/report_service.py` — 428
7. `app/schemas/ai.py` — 418
8. `app/services/analytics_math.py` — 388
9. `app/services/ai_contract.py` — 356
10. `app/services/device_service.py` — 300
11. `app/repositories/health_record_repository.py` — 195
12. `app/services/analytics_config.py` — 180
13. `app/api/devices.py` — 178
14. `app/schemas/health_record.py` — 178
15. `app/core/errors.py` — 172

**Files above 400 lines:** `app/services/ai_service.py` (760), `app/services/readiness.py` (602), `app/services/auth_service.py` (471), `app/services/sync_service.py` (460), `app/services/analytics_service.py` (444), `app/services/report_service.py` (428), `app/schemas/ai.py` (418).

Raw data saved to `docs/cleanup/raw/01c-backend-app-tree.txt`.
- `docs/security/authentication.md` — matches auth implementation

| `docs/engineering/mobile/task-jalali-picker-overflow-report.md` | Verbose but clear | `mobile-jalali-picker-overflow-fix.md` |
| `docs/engineering/mobile/task-jalali-picker-report.md` | Verbose but clear | `mobile-jalali-calendar-dates.md` |
| `docs/engineering/mobile/task-jalali-weekday-labels-report.md` | Verbose but clear | `mobile-jalali-weekday-labels-farsi.md` |
| `docs/engineering/mobile/task-insights-selector-3x3-report.md` | Clear enough | `mobile-insights-3x3-selector.md` |
| `docs/engineering/mobile/task-hotfix-latest-values-cache.md` | "Hotfix" is vague | `mobile-latest-values-cache-invalidation.md` |
| `docs/engineering/mobile/task-gauge-redesign-report.md` | "TEST P1 report" prefix | `mobile-latest-values-gauges-redesign.md` |
| `docs/engineering/mobile/task-health-gauges.md` | Clear enough | `mobile-circular-health-gauges.md` |
| `docs/engineering/task-one-device-area-report.md` | "One Device Area" is vague | `backend-unified-device-area.md` |
| `docs/engineering/task-problems-16-report.md` | "16 IDE Problems" | `backend-ide-problems-resolution.md` |
| `docs/engineering/mobile/task-duplicate-record-fix-report.md` | "Duplicate Health Record" is clear | `mobile-duplicate-health-record-fix.md` |
| `docs/engineering/mobile/task-analyze-zero-report.md` | "Analyze Zero" is opaque | `mobile-analyzer-errors-zero.md` |
| `docs/engineering/mobile/task-build-fix-report.md` | "Build Fix" is vague | `mobile-flutter-build-fix.md` |
| `task-devices-to-profile-report.md` | At root, wrong location | `mobile-device-status-to-profile.md` (in docs/engineering/mobile/) |
| `docs/engineering/backend-full-description.txt` | "full_description" is vague | `backend-complete-file-inventory.txt` |
| `docs/design/DESIGN.md` | "Skylearn" — unrelated project name | [unclear] — appears to be from a different project |

### B4. Broken links

Broken link check is pending — need to scan all markdown files for `](` links and `[text](path)` references. Raw link scan written to `docs/cleanup/raw/01b-broken-links.txt`.
