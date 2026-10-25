# Project Map — Test-P1

Based on snapshot commit 9953509 (tag pre-cleanup), branch cleanup/restructure.

Tags: [keep] = keep as-is, [move] = move to different location, [merge] = merge with another file, [delete?] = consider deletion, [unclear] = purpose not fully understood.

---

## Root

| Entry | Role | Tag |
|---|---|---|
| .gitignore | Global ignore rules for Python, Flutter, Android, iOS, editors, and junk artifacts | [keep] |
| lembic.ini | Alembic database migration configuration; byte-identical duplicate of ackend/alembic.ini | [delete?] |
| README.md | Project overview, layout diagram, backend quick start | [keep] |
| 	ask-devices-to-profile-report.md | Task report about moving device status from Home to Profile screen | [move] |
| scripts/ | Empty directory - no scripts | [unclear] |
| 	estp1.db | SQLite database file (untracked, gitignored) | [keep] |
| .venv/ | Python virtual environment (untracked, gitignored) | [keep] |
| .pytest_cache/ | pytest cache (untracked, gitignored) | [keep] |
| .ruff_cache/ | ruff cache (untracked, gitignored) | [keep] |

---

## backend/

| Entry | Role | Tag |
|---|---|---|
| README.md | Backend setup, run, quality check instructions | [keep] |
| 
equirements.txt | Pinned production dependencies | [keep] |
| 
equirements-dev.txt | Dev dependencies (pytest, ruff) | [keep] |
| lembic.ini | Alembic config (duplicate of root copy) | [delete?] |
| pyproject.toml | Ruff and pytest configuration | [keep] |
| check_alembic.py | Root-level diagnostic script (not imported by any module) | [unclear] |
| check_db.py | Root-level diagnostic script (not imported by any module) | [unclear] |
| 	estp1.db | SQLite database (untracked, gitignored) | [keep] |
| .venv/ | Python virtual environment (untracked, gitignored) | [keep] |
| pp/ | Application source code | |
| pp/api/ | FastAPI route handlers - all 34 endpoints | [keep] |
| pp/api/v1.py | API v1 router registration | [keep] |
| pp/api/auth.py | Authentication endpoints | [keep] |
| pp/api/health.py | Health check endpoints | [keep] |
| pp/api/profile.py | Profile endpoints | [keep] |
| pp/api/records.py | Health record endpoints | [keep] |
| pp/api/devices.py | Device registration endpoints | [keep] |
| pp/api/sync.py | Synchronization endpoints | [keep] |
| pp/api/analytics.py | Analytics endpoints | [keep] |
| pp/api/ai.py | AI chat/analysis endpoints | [keep] |
| pp/api/reports.py | Reports endpoints | [keep] |
| pp/api/deps.py | FastAPI dependencies (auth context, require_user) | [keep] |
| pp/core/ | Core infrastructure | |
| pp/core/config.py | Pydantic Settings with env_file support | [keep] |
| pp/core/errors.py | Error envelope types | [keep] |
| pp/core/security.py | Token parsing, password hashing | [keep] |
| pp/core/middleware.py | HTTP middleware | [keep] |
| pp/core/rate_limit.py | In-process rate limiter | [keep] |
| pp/db/ | Database layer | |
| pp/db/session.py | SQLAlchemy engine and session factory | [keep] |
| pp/db/base.py | Declarative base | [keep] |
| pp/models/ | SQLAlchemy ORM models | |
| pp/models/user.py | User and UserProfile models | [keep] |
| pp/models/health.py | HealthRecord, HealthSource, Device, SyncState, SyncBatch models | [keep] |
| pp/models/common.py | TimestampMixin | [keep] |
| pp/models/derived.py | Derived tables (Conversation, ChatMessage, Insight, ReadinessResult, Report) | [keep] |
| pp/repositories/ | Data access layer | |
| pp/repositories/user_repository.py | User data access | [keep] |
| pp/repositories/health_record_repository.py | Health record data access | [keep] |
| pp/repositories/device_repository.py | Device data access | [keep] |
| pp/repositories/health_source_repository.py | Health source data access | [keep] |
| pp/repositories/sync_state_repository.py | Sync state data access | [keep] |
| pp/repositories/sync_batch_repository.py | Sync batch data access | [keep] |
| pp/repositories/readiness_result_repository.py | Readiness result data access | [keep] |
| pp/repositories/insight_repository.py | Insight data access | [keep] |
| pp/repositories/report_repository.py | Report data access | [keep] |
| pp/repositories/conversation_repository.py | Conversation data access | [keep] |
| pp/schemas/ | Pydantic API schemas | |
| pp/schemas/auth.py | Auth request/response schemas | [keep] |
| pp/schemas/profile.py | Profile schemas | [keep] |
| pp/schemas/health_record.py | Health record schemas | [keep] |
| pp/schemas/device.py | Device schemas | [keep] |
| pp/schemas/sync.py | Sync schemas | [keep] |
| pp/schemas/analytics.py | Analytics schemas | [keep] |
| pp/schemas/ai.py | AI schemas (418 lines - largest schema file) | [keep] |
| pp/schemas/report.py | Report schemas | [keep] |
| pp/schemas/common.py | Common schemas (PageMeta) | [keep] |
| pp/schemas/health.py | Health check schemas | [keep] |
| pp/services/ | Business logic layer | |
| pp/services/auth_service.py | Authentication business logic (471 lines) | [keep] |
| pp/services/health_record_service.py | Health record business logic | [keep] |
| pp/services/device_service.py | Device business logic | [keep] |
| pp/services/profile_service.py | Profile business logic | [keep] |
| pp/services/sync_service.py | Sync business logic (460 lines) | [keep] |
| pp/services/analytics_service.py | Analytics business logic (444 lines) | [keep] |
| pp/services/analytics_math.py | Analytics math (388 lines) | [keep] |
| pp/services/analytics_config.py | Analytics configuration | [keep] |
| pp/services/readiness.py | Readiness computation (602 lines) | [keep] |
| pp/services/report_service.py | Report generation (428 lines) | [keep] |
| pp/services/ai_service.py | AI service (760 lines - largest app file) | [keep] |
| pp/services/ai_contract.py | AI contract definitions (356 lines) | [keep] |
| pp/services/ai_providers/ | AI provider implementations | |
| pp/services/ai_providers/base.py | AI provider base class | [keep] |
| pp/services/ai_providers/factory.py | AI provider factory | [keep] |
| pp/services/ai_providers/fake.py | Fake AI provider for testing | [keep] |
| pp/services/ai_providers/anthropic.py | Anthropic AI provider | [keep] |
| pp/services/ai_providers/http_provider.py | HTTP AI provider (not imported by any module) | [unclear] |
| pp/services/ai_providers/openai_compatible.py | OpenAI-compatible AI provider | [keep] |
| pp/services/otp_providers.py | OTP delivery providers | [keep] |
| pp/services/social_providers.py | Social identity providers | [keep] |
| 	ests/ | Backend test suite (23 files, 625 tests) | [keep] |
| lembic/ | Migration environment (7 revisions, single head) | [keep] |

---

## mobile/

| Entry | Role | Tag |
|---|---|---|
| README.md | Mobile project setup, prerequisites, build instructions | [keep] |
| pubspec.yaml | Flutter dependencies, assets, fonts, l10n config | [keep] |
| pubspec.lock | Locked dependency versions | [keep] |
| nalysis_options.yaml | Dart analyzer configuration | [keep] |
| l10n.yaml | Localization configuration | [keep] |
| .dart_tool/ | Dart tool artifacts (untracked, gitignored) | [keep] |
| uild/ | Flutter build output (untracked, gitignored) | [keep] |
| nalyze_output.txt | Flutter analyze output artifact (untracked, 47KB) | [delete?] |
| ndroid/ | Android host app | [keep] |
| ios/ | iOS host app | [keep] |
| ssets/ | Branding images and fonts | [keep] |
| lib/ | Dart application source | |
| lib/app/ | App entry, shell, constants, router | [keep] |
| lib/main.dart | App entry point (NOT TRACKED - missing from git!) | [unclear] |
| lib/core/ | Core infrastructure | |
| lib/core/database/ | Local SQLite database (sqflite) | [keep] |
| lib/core/network/ | API client (Dio), DTOs, token store | [keep] |
| lib/core/theme/ | Theme controller and store | [keep] |
| lib/core/utils/ | Jalali dates, Persian numbers | [keep] |
| lib/core/features/ | Cross-cutting feature services | |
| lib/core/features/ai/ | AI DTOs, providers, repository | [keep] |
| lib/core/features/analytics/ | Analytics DTOs, providers, repository | [keep] |
| lib/core/features/connected_devices/ | Connected devices controller, repository, state | [keep] |
| lib/core/features/devices/ | Device registry (store, controller, repository, status) | [keep] |
| lib/core/features/health/ | Health platform bridge, import, aggregation (13 files) | [keep] |
| lib/core/features/reports/ | Report DTOs, cache, repository | [keep] |
| lib/core/features/sync/ | Sync engine, controller, repository | [keep] |
| lib/design_system/ | UI components, theme tokens | [keep] |
| lib/features/ | App-facing feature modules | |
| lib/features/auth/ | Authentication UI (login, OTP, sign-up, social) | [keep] |
| lib/features/home/ | Home screen, dashboard, latest values, readiness, sync status | [keep] |
| lib/features/profile/ | Profile UI, connected devices screen | [keep] |
| lib/features/records/ | Health record entry, list, local storage | [keep] |
| lib/features/reports/ | Report forms, screens, controllers | [keep] |
| lib/features/insights/ | Insights screen, trend charts | [keep] |
| lib/features/onboarding/ | Onboarding flow | [keep] |
| lib/features/ai/ | AI chat screen, controller | [keep] |
| lib/l10n/ | Localization | |
| lib/l10n/app_fa.arb | Farsi localization source | [keep] |
| lib/l10n/gen/app_localizations.dart | Generated localization (2,678 lines, tracked) | [keep] |
| lib/l10n/gen/app_localizations_fa.dart | Generated Farsi localization (1,376 lines, tracked) | [keep] |
| 	est/ | Widget tests (37 files, 344 tests) | [keep] |

---

## docs/

| Entry | Role | Tag |
|---|---|---|
| dr/ | 10 Architecture Decision Records (ADR-0001 through ADR-0010) | [keep] |
| pi/ | 7 API contract documents + mobile-contract + openapi-notes | [keep] |
| domain/ | Domain model overview and health data domain | [keep] |
| design/DESIGN.md | 'Skylearn' kids' edtech design system - unrelated to Test-P1 health app | [unclear] |
| engineering/ | Engineering docs: backend-freeze, stack, synchronization, analytics, AI contract, development guide, backend-full-description.txt | [keep] |
| engineering/mobile/ | Mobile-specific docs: dev-setup, iOS-handoff, rules, AI architecture, 30+ task reports | [keep] |
| security/authentication.md | Authentication security design and rationale | [keep] |
| cleanup/00-baseline.md | Phase 0 baseline (temporary workspace) | [keep] |
| cleanup/01-inventory.md | Phase 1 inventory (this file) | [keep] |
| cleanup/01-project-map.md | Phase 1 project map (this file) | [keep] |
| cleanup/raw/ | Raw data files | [keep] |

---

## Other (untracked, not in repo)

| Entry | Role | Tag |
|---|---|---|
| C:\Users\Salar_vljd\Desktop\1\Test-P1-pre-cleanup.bundle | Git backup bundle (25.6 MB) | [keep] |
