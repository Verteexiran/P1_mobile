# AI Contract — Test-P1 Backend v1 (Task A9)

Status: **implemented**. The backend owns the contract, never the model.

## 1. What the backend owns (and what it does not)

| Backend owns | Backend never does |
|---|---|
| Controlled `HealthContext` (range, metrics, A8 facts, numerical truth) | Run a model, call a cloud provider, load weights, stream tokens |
| Strict output schemas and the truth validator | Fine-tuning, training, or any model dependency |
| Version negotiation + capability gating | A vendor/model allow-list — `model_id` is opaque |
| Storage: conversations + analysis insights | Generate AI text server-side |
| Quotas: daily cap, thread cap, bounded context | Unbounded reads of health history |

Rules live in `app/services/ai_contract.py` (pure, no I/O):
`CONTRACT_VERSION = "1.0"`, `CONTRACT_MAJOR = 1`, per-operation
look-backs, required capabilities, bounds (`MAX_CONTEXT_DAYS = 90`,
`MAX_CONTEXT_METRICS = 12`, `MAX_MESSAGE_CHARS = 4000`,
`MAX_REPLY_CHARS = 4000`, `MAX_MESSAGES_PER_DAY = 100`,
`MAX_CONVERSATION_MESSAGES = 200`).
Orchestration in `app/services/ai_service.py`; persistence in
`conversation_repository.py` / `insight_repository.py` (user-scoped).

## 2. Versioning and compatibility

Every response advertises `contract_version: "1.0"`.
A client-sent version with a different **major** is rejected loudly
(`422 unsupported_contract_version`); a different **minor** is accepted
(additive-only v1, ADR-0004). Adding a field, operation, or intent is a
minor bump; removing or retyping is major (requires `/api/v2`).

`GET /ai/status` advertises `MINIMUM_MODEL_CAPABILITIES` so the client
can hide AI entry points when its model is too small.

## 3. Capability gating (not model gating)

Operations require booleans, never product names. Chat (both intents)
requires `chat`; analysis (all four operations) requires `chat` plus
`structured_output`. A missing capability is a `422
invalid_model_capabilities`. Streaming and size advisories stay bounded
by the server caps regardless of what the client declares.

## 4. Controlled context (HealthContext)

`AIContextRequest {range?, metrics[], days?, include_profile?,
contract_version?}` builds `HealthContext {range, metrics, profile?,
analytics?, insights?, empty_reason?, numbers, contract_version,
generated_at}`. Absolute dates or `last_N_days` (1-90, default 7);
at most 12 metric keys. The profile sliver carries only a display name,
an age band plus gender, and canonical height/weight — never
credentials. Analytics ships per-metric summary facts, baselines, and
readiness facts — never raw health rows. Every quotable value appears
in `numbers` with a unique `key`, `unit`, window, and `origin`
(`summary | trend | baseline | readiness | coverage | profile`).
When there is nothing to publish, the context ships with
`empty_reason` so the model can say so instead of inventing data.

## 5. The six operations

`POST /ai/analysis` handles `health_summary` (7 d),
`insight_explanation` (14 d, requires `question`), `weekly_recap`
(7 d), and `monthly_recap` (30 d). `POST /ai/messages` handles chat
(`intent: chat`) and direct health questions (`intent:
health_question`), threaded by `conversation_id`. Both write paths take
the model's `reply {text, numbers_used[]}` from the client, validate it
(see next section), and store it: analysis answers as `Insight` rows
with kind `ai_<operation>` and an `ai_` payload block recording
`model_id`, `runtime`, `contract_version`, and `operation`; chat turns
as `Conversation` plus `ChatMessage(role=assistant)` rows.

## 6. Output validation (numerical truth)

`validate_content` rejects as `422 validation_error` with distinct
types: `empty_reply` (blank text), `reply_too_long` (over 4000 chars),
`unknown_number_key` (`numbers_used` names a key never published), and
`unbacked_number` (any numeric value in the text no published number
supports — exact, rounded to fewer decimals, or percentage rendering of
a 0-1 ratio). The backend never rewrites wording; it refuses unbacked
text and stores the stripped original.

## 7. Security, quotas, isolation

Identity comes only from the access token (ADR-0002); every read and
write is `user_id`-scoped, so a foreign or unknown `conversation_id` is
an indistinguishable `404`. Both messages of a chat turn see only the
caller's data. Logs carry counts and ids, never message text or tokens.
Quotas: the daily assistant-message count gives `429 rate_limited`
(with `Retry-After`); a full thread gives `422 conversation_full`.
Empty stores are explicit: analysis returns a valid context plus a
stored, clearly-marked placeholder insight (`ai_platform.empty_context`).

## 8. Model-independence guarantee

`AIModelMetadata` carries only `model_id` (opaque), `version`,
`runtime` (`on_device | remote | unknown`), and capabilities. The test
`test_backend_names_no_specific_model` scans `backend/app`,
`docs/api/ai.md`, and this file and fails on any vendor or product
name; `test_chat_survives_any_future_model` runs four unknown future
models end to end. Swapping models changes that string and nothing else.

## 9. Related files

Schemas: `backend/app/schemas/ai.py` (A3 frozen shapes plus A9
additive context/analysis/chat). Endpoints: `backend/app/api/ai.py`
(`/status`, `/context`, `/analysis`, `/messages`). Client reference:
`docs/api/ai.md`. Mobile overview: `docs/api/mobile-contract.md`.
Report: `docs/engineering/task-a9-report.md`.

