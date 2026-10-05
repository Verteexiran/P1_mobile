# AI API — `/api/v1/ai` (Task A9)

Status: IMPLEMENTED. Design: `docs/engineering/ai-contract.md`.
Schemas: `backend/app/schemas/ai.py`. Errors:
`docs/api/mobile-contract.md` section 3.

## GET `/api/v1/ai/status` — 200

Call before offering any AI feature in the UI.

Response (`AiStatusResponse`):

```json
{
  "available": true,
  "provider": null,
  "model": null,
  "capabilities": ["chat", "insight"],
  "limits": {
    "max_message_chars": 4000,
    "max_messages_per_day": 100,
    "max_conversation_messages": 200
  }
}
```

Client rules:

- `available == false` → hide AI entry points entirely.
- Enforce `limits` client-side before sending.
- `provider`/`model` may be `null` while still `available`;
  do not require them.
- Errors: `401`, `422` (see contract doc section 7).

## POST `/api/v1/ai/messages` — 200

Send one user message; receive the stored assistant reply.

Request (`AiMessageRequest`):

```json
{
  "conversation_id": null,
  "message": "How did I sleep this week?",
  "context": {"include": ["readiness", "recent_records"], "days": 7}
}
```

- `conversation_id` — `null` starts a new conversation; the response returns
  the id to reuse. Passing an id you do not own → `404`.
- `message` — 1–4000 chars.
- `context` — optional. `include` items: `readiness`, `recent_records`
  (max 4 entries); `days` 1–90, default 7. Omitting `context` shares nothing
  beyond the message text.

Response 200 (`AiMessageResponse`):

```json
{
  "conversation_id": 9,
  "message": {
    "id": 42,
    "role": "assistant",
    "content": "You averaged 7.4 hours of sleep over the last 7 days.",
    "created_at": "2026-10-03T10:30:00Z"
  },
  "finish_reason": "stop"
}
```

- `finish_reason` enum: `stop` (complete), `length` (truncated — show as-is
  or offer "continue"), `error` (partial failure; `content` explains).
- The user's own message is not echoed back — persist it locally when sent.
- Errors: `401`, `404` (unknown conversation), `422`
  (invalid content, version, capabilities, thread full),
  `429 rate_limited`.

## Conversation model (client side)

- Store `conversation_id` per thread locally; message history lives in the
  server's conversation (and a local cache for offline reading).
- Rendering: `role` is always `"assistant"` for server replies; user bubbles
  come from local history.
- Never send health records in `message` text — use `context.include` so the
  server controls exactly what the model sees.

## More AI operations

- `POST /api/v1/ai/analysis` validates and stores one analysis answer
  (`health_summary`, `insight_explanation`, `weekly_recap`,
  `monthly_recap`).
- `POST /api/v1/ai/context` returns the controlled `HealthContext`
  plus the numerical truth. Full shapes: contract doc sections 4-6
  and the live OpenAPI document.
