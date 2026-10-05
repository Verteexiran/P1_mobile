# Task A9 Report — Model-independent AI contract

Date: 2026-10-04. Environment: Windows 11, VS Code terminal
(PowerShell), Python 3.13. Read first:
`docs/engineering/task-a3-report.md` (frozen contract),
`docs/engineering/ai-contract.md` (this task's design doc),
`docs/api/ai.md` (client reference), `docs/adr/ADR-0002` +
`ADR-0003` + `ADR-0004`.

Goal: implement the model-independent AI contract on top of the A8
analytics engine — controlled `HealthContext`, strict output
validation against the published numerical truth, versioned and
capability-gated operations, and storage — without running any model.

## Files created (code)

New modules (no new runtime dependencies, no migration):

- `backend/app/services/ai_contract.py` — pure rules, no I/O:
  `CONTRACT_VERSION = "1.0"`, per-operation look-backs
  (`health_summary` 7 d, `insight_explanation` 14 d, `weekly_recap`
  7 d, `monthly_recap` 30 d), `REQUIRED_CAPABILITIES`, bounds
  (90 d / 12 metrics / 4000 chars / 100 msgs-day / 200 msgs-thread),
  version compatibility, and `validate_content`.
- `backend/app/services/ai_service.py` — orchestration: context from
  A8 aggregates (`_window`, `_series_context`, `_readiness_context`,
  `_profile_context`), `_limits`, `_capabilities`, stores via the new
  repositories, logs counts only.
- `backend/app/repositories/conversation_repository.py` —
  `create/get_for_user/add_message/count_messages/count_messages_since`.
- `backend/app/repositories/insight_repository.py` —
  `create/get_for_user/list_for_user`.
- `backend/tests/test_ai_a9.py` — 104 tests (see coverage below).

## Files created (docs)

- `docs/engineering/ai-contract.md` — the design doc.
- `docs/engineering/task-a9-report.md` — this report.

## Files changed

Schemas (`backend/app/schemas/ai.py`, additive-only): `AIModelRuntime`,
`AINumberOrigin`, `AIAnalysisOperation`, `AIChatIntent`,
`AIModelCapabilities`, `AIModelMetadata`, `AIContextRange`,
`AINumber`, `AITrendFact`, `AIBaselineFact`,
`AIReadinessComponentFact`, `AIReadinessFact`, `AICoverageFact`,
`AIProfileContext`, `AIAnalyticsContext`, `HealthContext`,
`AIGeneratedContent`, `AIContextRequest/Response`,
`AIAnalysisRequest/Result`; `AIChatRequest/Response` extend the frozen
A3 `AiMessageRequest/Response`. No frozen field touched.

API (`backend/app/api/ai.py`): the four operations are real —
`/status`, `/context`, `/analysis`, `/messages` — with `AI_RESPONSES`
(401/422), `QUOTA_RESPONSES` (+429), `CHAT_RESPONSES` (+404); no `501`
left on any AI route.

Exports: `app/services/__init__.py`, `app/repositories/__init__.py`.

Tests: `contract_examples.py` gained 19 A9 example entries
(A3 frozen block untouched); `test_openapi_a3.py` gained the AI sets
(`AI_OPERATIONS` in `IMPLEMENTED_OPERATIONS`, `CREDENTIAL_OPERATIONS`,
`RECORD_404_OPERATIONS`, `QUOTA_LIMITED_OPERATIONS`, `CORE_SCHEMAS`)
and the "Task A9" implemented comment.

Docs: `docs/api/ai.md` rewritten (implemented; vendor names removed —
see the `DOCSCAN_CLEAN` note below); `docs/api/mobile-contract.md`
(status banner, AI row, checklist); `docs/api/openapi-notes.md`
(router paragraph, 501 scope, note 3); `docs/engineering/development.md`
(A9 adds no migration); `README.md` (A1–A9).

## Behavior delivered

The six surfaces from the brief, as four HTTP operations:

- Health summary / weekly / monthly recaps and insight explanations
  via `POST /ai/analysis` (server picks the look-back per operation).
- Chatbot responses and basic health-question answers via
  `POST /ai/messages` (`intent: chat | health_question`).
- Capability/status via `GET /ai/status` (availability, limits,
  contract version, supported operations/intents, minimum model
  capabilities; `provider`/`model` stay `null`).
- Controlled context via `POST /ai/context` — the only health data
  any model ever sees (range + allow-listed metrics + A8 facts +
  profile sliver + `numbers` truth set; never raw rows).
- Numerical truth: analytics is the only source of quotable values;
  `validate_content` enforces it (exact, fewer-decimal, or percentage
  rendering of a 0–1 ratio). Missing data is explicit (`empty_reason`,
  withheld readiness, placeholder insight) — never invented.
- Strict output: blank, over-long, unknown-key, and unbacked replies
  are `422` with distinct error types; nothing malformed is stored.
- Version compatibility: same-major-minor accepted, different-major
  rejected; capability gating per surface; no frozen shape broken.

## Test coverage (104 A9 tests)

| Requirement | Tests |
|---|---|
| Valid request (version, capability, range, metrics) | version-compat suite, capability gates, range/metric bounds |
| Invalid request | range/matrix suites, chat 422 param suite, analysis param suite |
| Valid response | analysis operation/inc/insight suites, chat round-trips, future-model suite |
| Malformed AI response | content-gate unit suites (empty/long/unknown-key/unbacked) |
| Missing data | empty-context suites (analysis placeholder + chat truth) |
| Version compatibility | accept/reject matrices + status/analysis/chat propagation |
| Operations | all six: 4 analysis ops + 2 chat intents + status + context endpoints |
| Auth/isolation | 401 suites, per-user scoping, no-`user_id`-in-schema guard |
| Quotas | daily 429, thread-full 422, user-vs-assistant counting |
| Model independence | backend-names scan, import scan, requirements scan, future-model e2e |

Quality gate:

```text
pytest                       571 passed (A8 baseline 467 + 104 A9)
ruff check                   clean
ruff format --check          clean (83 files)
alembic current              a8b7c6d5e4f3 (head); no new migration
model-name scan              DOCSCAN_CLEAN over backend/app + both AI docs
```

## Problems found and fixed in this session

One real defect surfaced while finishing the docs (fixed before this
report — the suite is green):

1. **Inherited `docs/api/ai.md` named real products** (`provider:
   "openai"`, `model: "gpt-4o-mini"`), which would have violated the
   brief's "no specific model name" rule in the one file the mobile team
   reads first. Rewrote the page as implemented (live shapes, 401/422
   plus 404/429, no vendor strings); verified with a `DOCSCAN_CLEAN`
   scan over `backend/app` + both AI docs.

No engine defect: the A9 service code was already written and its 104
tests were already green; this session closed the doc gap above and
re-verified the gates. (A suspected `HealthContext` example gap was
checked and does not exist — all 19 A9 entries are registered and the
strict contract test covers them.)

## Deliberately out of scope

- No model, no weights, no inference, no streaming endpoint, no token
  usage accounting — the backend validates and stores text supplied by
  the client's model.
- No new tables: conversations/messages/insights reuse the A2 schema.
- No server-side prompt templates — the contract ships facts, not prose
  instructions.
- No report integration yet — insights carry `contract_version` so a
  future report can cite which contract validated them.

## Remaining follow-ups

- `conversations`/`insights` have no retention policy yet; a compaction
  job may be wanted once chat is used heavily.
- `MAX_MESSAGES_PER_DAY = 100` and the per-operation look-backs are
  product decisions in `ai_contract.py`; changing them needs no shape
  change (minor version at most).
- A scheduled pre-build of `HealthContext` per user (instead of
  read-through) can be added without any contract change.

## Success-condition checklist

1. Contract works with a larger model, a smaller model, and a future
   model — done (`test_chat_survives_any_future_model`, opaque
   `model_id`, capability gating).
2. No fine-tuning/training/runtime dependency — done (import scan +
   requirements scan + pure `ai_contract.py`).
3. Controlled `HealthContext` with explicit selection — done (range +
   metric allow-list + A8 facts + profile sliver + truth set).
4. Analytics is the source of truth — done (`validate_content`,
   `unbacked_number` / `unknown_number_key` rejections).
5. Strict output schemas — done (blank/long/unknown/unbacked all 422).
6. Operations defined — done (4 analysis ops + 2 chat intents + status
   + context; no frozen shape broken).
7. Automated tests for every rule — done (104 A9 tests; suite 571 green).
8. Docs written: `docs/engineering/ai-contract.md` (new),
   `docs/api/ai.md` (rewritten), this report (new),
   `docs/api/mobile-contract.md`, `docs/api/openapi-notes.md`,
   `docs/engineering/development.md`, `README.md` — done.
9. Quality gate green — done (see above). No commit made (per instruction).
