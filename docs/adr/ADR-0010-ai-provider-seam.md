# ADR-0010: AI Provider Seam (Optional Server-Side Generation)

Status: Accepted — 2026-10-21 (Task A9/A10 follow-up)

## Context

ADR-0003 froze the rule that "the backend never calls a cloud provider" and
never runs a model: AI text is produced by the client's own model, and the
server only publishes a controlled, bounded context. ADR-0009 reinforced
that the backend must not name a specific model or runtime.

A deployment may still want the server to generate the reply itself (a
hosted/offline-capable mode), provided the privacy contract is preserved:
the server only ever sees the same bounded context it already publishes, and
the model only ever quotes published numbers.

## Decision

1. Relax ADR-0003 exactly once, and only inside `app/services/ai_providers/`.
   That package is the **sole** place that may name an external AI vendor,
   its URLs, or import an HTTP client. Everything else (service, contract,
   API, schemas) stays vendor-free, enforced by the freeze-guard tests in
   `tests/test_ai_a9.py`.
2. One interface, `AiProvider` (`generate(request) -> str`), with typed
   errors (`AiProviderError` and subclasses). Implementations: `fake`
   (offline, deterministic), `openai_compatible`, `anthropic`, plus a
   shared `http_provider` transport.
3. Selection is by configuration (`AI_PROVIDER`, default unset/`local`),
   never by the end user. The owner deploys ONE mode:
   - `local`: the phone generates and submits `reply` (the original A3 path).
   - `server`: the backend generates via the configured provider.
4. `GET /ai/status` reports `server_generates_content`, plus `provider` and
   `model` when server mode is active; both stay `null` in local mode so no
   client is led to expect a server model. No model is ever named in the
   default configuration.
5. The provider receives only the fixed system prompt, the validated context
   block, and bounded conversation history — never credentials, tokens, or
   raw health rows the contract did not publish.

## Consequences

- The backend can optionally generate replies without weakening the
  numerical-truth or privacy contract: replies are still validated against
  published numbers.
- Adding a new vendor is one class in `ai_providers/` plus a config entry;
  no service, contract, or API change is required.
- Cost: `httpx` becomes a runtime dependency (moved from dev to
  `requirements.txt`), and the freeze-guard gains a single, explicit
  carve-out for `app/services/ai_providers/`.