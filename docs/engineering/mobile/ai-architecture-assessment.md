# AI Architecture Assessment — Local Model + External API (READ-ONLY)

Status: investigation only — 2026-10-17.
configuration were changed; this report is the only file created. Evidence style:
`path` + function/test name (+ line where useful). Framing rules come from
`docs/engineering/mobile/rules.md`: local-first (#6), backend identity from the
bearer token only (#4), no medical interpretation (#7), never log health values or
AI text and no secrets in source (#8), dependencies only when named (#10).

## 1. What the backend AI layer actually does today

**Surface — four real routes, no 501 stubs.** `backend/app/api/ai.py` (router
prefix `/ai`, mounted by `app/api/v1.py`):

- `ai_status` — `GET /ai/status`
- `ai_context` — `POST /ai/context`
- `ai_analysis` — `POST /ai/analysis`
- `send_message` — `POST /ai/messages`

Task A9 implemented them all: the `AI_RESPONSES` comment in `ai.py` (lines 45–50)
declares only 401/422 (plus 404/429 on chat), and `docs/engineering/backend-freeze.md`
confirms "501 nowhere". All four paths are in the frozen `CONTRACT_PATHS` of
`backend/tests/test_openapi_a3.py` (lines 37–40).

**POST /ai/messages is neither a stub nor an echo — it is a validator/store that**
**requires the caller to supply the answer.** Flow in `AiService.chat()`
(`backend/app/services/ai_service.py`, lines 329–383):

1. `contract.require_compatible(...)` + `contract.require_capabilities(...)`
   (`model` is optional; a declared model must have `chat`).
2. `_require_reply(payload.reply)` (call at line 346, definition lines 116–131):
   **a request without `reply` raises `422 validation_error` with type**
   **`missing_reply`** — its docstring says "the backend never writes AI text
   itself".
3. Daily quota: `ConversationRepository.count_messages_since` counts **assistant**
   rows only → `429 rate_limited` at `MAX_MESSAGES_PER_DAY = 100`
   (`ai_contract.py:95`).
4. `_conversation_for` — creates a thread (title = the first line of the user) or
   raises `404 not_found` for a foreign/unknown id (ADR-0002 scoping),
   `conversation_full` at `MAX_CONVERSATION_MESSAGES = 200`.
5. `contract.validate_content(reply, numbers)` — the numerical-truth gate
   (blank → `empty_reply`, >4000 chars → `reply_too_long`, unknown key →
   `unknown_number_key`, invented number → `unbacked_number`; all 422).
6. Stores both rows via `ConversationRepository.add_message(...)` (roles "user"
   and "assistant") and returns `AIChatResponse` with `finish_reason="stop"`.
So **answer text comes from the client-side model**, submitted as
`reply {text, numbers_used[]}`, then validated and persisted into `chat_messages`.
Proof that the caller must generate it: `backend/tests/test_ai_a9.py`:
`test_chat_rejects_invalid_requests_with_422` expects **422** for the body
`{"message": "hi"}` (line 1034). It is not an echo either — the user message
itself is never returned (`docs/api/ai.md`: "The user message is not
echoed back"; mobile keeps a local echo, `AiBubbleRole.user` in
`mobile/lib/features/ai/ai_controller.dart`). `POST /ai/analysis` follows the
identical pattern for the four server-windowed operations (`AiService.analysis`,
`_require_reply` at line 273), storing an `Insight` with `kind="ai_<operation>"`
(`INSIGHT_KIND_PREFIX = "ai_"`, `ai_service.py:62`) plus an `ai_` payload block
(model metadata, operation, contract_version, range).

**GET /ai/status** — `AiService.status()` (lines 165–186) returns:

- `available=true`, `provider=null`, `model=null`, `capabilities=["chat","insight"]`
- `limits {max_message_chars: 4000, max_messages_per_day: 100,`
  `max_conversation_messages: 200}`
- `contract_version="1.0"`, **`server_generates_content=false`**
- `supported_operations` (health_summary, insight_explanation, weekly_recap,
  monthly_recap), `supported_intents` (chat, health_question)
- `required_model_capabilities` = `MINIMUM_MODEL_CAPABILITIES`
  (`ai_contract.py:75`: chat, structured_output, 8 context messages, 4000 chars)
- `max_context_metrics=12`, `max_context_days=90`

**Why:** it is a static capability document so the app can (a) hide AI entry points
when `available=false`, (b) enforce limits client-side before sending, (c) check
its model against `required_model_capabilities` (ai-contract.md section 2).
`provider`/`model` stay null *because the server runs no model* (docstring lines
166–171), asserted by `test_status_advertises_the_contract_without_naming_a_model`
(`test_ai_a9.py:536–538`), and `test_status_does_not_leak_any_data` proves the
probe is identical for every user.

**Critical live mismatch:** the shipped F08 client
(`mobile/lib/core/features/ai/ai_repository.dart`, `AiRepository.sendMessage`)
posts only `{conversation_id, message}` — against this backend **every real send**
**returns 422 `missing_reply`**. The F08 tests pass because they mock the adapter
(`mobile/test/ai_repository_test.dart` asserts exactly that reply-less body).
See gap #1 in section 8.