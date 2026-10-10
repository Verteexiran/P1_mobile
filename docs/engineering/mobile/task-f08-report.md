# F08 report — AI chat screen (backend contract only)

Backend-contract chat tab over `GET /ai/status` + `POST /ai/messages`
only. No AI SDK, no model download, no diagnosis banner.

## Files created
- `mobile/lib/core/features/ai/ai_dtos.dart` — `AiLimitsDto`,
  `AiStatusDto`, `AiChatMessageDto`, `AiMessageResponseDto` with lenient
  `fromJson` (unknown keys ignored, rule 4).
- `mobile/lib/core/features/ai/ai_repository.dart` — `AiRepository` with
  `status()` and `sendMessage({conversationId, message})` over
  `ApiClient.getJson/postJson`. Never throws, never logs chat text,
  never sends `user_id`, omits `context` (shares nothing beyond text).
- `mobile/lib/core/features/ai/ai_providers.dart` —
  `aiRepositoryProvider` (same shape as the analytics provider).
- `mobile/lib/features/ai/ai_controller.dart` — `AiChatController`
  (`Notifier<AiChatState>`): status gate first, one message in flight,
  in-memory `conversationId` per the contract, 429 latches the quota
  flag, 404 resets the id, over-limit text rejected client-side.
- `mobile/test/ai_repository_test.dart` — 6 tests (status parse,
  unavailable, exact POST body, 429 + Retry-After, 404, 422).
- `mobile/test/ai_chat_test.dart` — 7 controller tests (gate,
  send/receive + id, quota latch, 404 reset, over-limit, error map).
- `mobile/test/ai_screens_test.dart` — 4 widget tests (unavailable,
  quota + disabled input, tinted bubbles + disclaimer, error mapping).

## Files changed
- `mobile/lib/features/ai/ai_screen.dart` — rewrote the placeholder:
  loading / calm unavailable / chat branches; Berry soft assistant
  bubbles vs Sky soft user bubbles (icon + color); input bar with a
  56 px send button; sending indicator; quota banner; fixed disclaimer
  `aiDisclaimer` under the chat (plain caption, never a banner).
- `mobile/lib/l10n/app_fa.arb` — 12 new Farsi-only keys
  (`aiUnavailableTitle/Body`, `aiLoading`, `aiInputHint`, `aiSend`,
  `aiTyping`, `aiQuotaTitle/Body`, `aiDisclaimer`, `aiTooLong`,
  `aiStatusFailedTitle`, `aiConversationReset`).
- `mobile/lib/l10n/gen/app_localizations.dart`,
  `mobile/lib/l10n/gen/app_localizations_fa.dart` — regenerated via
  `flutter gen-l10n`.

## Packages added
None (rule 10). No AI SDK or model code was added on purpose.

## Commands run (all inside `mobile/`)
- `dart format ...` (F08 files) — `Formatted 8 files (0 changed)`.
- `dart format --set-exit-if-changed lib/core/features/ai
  lib/features/ai test/ai_*.dart` — PASS (0 changed).
- `flutter analyze lib/core/features/ai lib/features/ai` —
  `No issues found!`.
- `flutter analyze` (whole project) — 11 infos, all pre-existing in
  untouched files (`sync_dtos.dart` braces, one unnecessary import in
  `insights_trend_chart.dart`); zero in F08 files.
- `flutter test test/ai_repository_test.dart test/ai_chat_test.dart
  test/ai_screens_test.dart` — **All 17 tests passed** (6 + 7 + 4).
- `flutter test` (whole suite) — 206 pass, 2 fail, both pre-existing
  in `test/records_local_test.dart` (schema index expectation: expects
  3 indexes, DB has 4 with `idx_records_owner_server`). Verified by
  stashing F08 files and re-running: same failure without F08.
- `flutter build apk --debug` — `Built
  build/app/outputs/flutter-apk/app-debug.apk` in 38.9 s (only
  cosmetic Gradle/JDK warnings, same as F00–F02).

## Test results
- Unavailable state: `available:false` shows the calm Farsi state with
  no input field.
- Send/receive: user echo + assistant reply appended, `conversation_id`
  kept (null on first send), typing row while in flight, bubbles use
  `berrySoft` / `primarySoft` with matching icons.
- 429 quota: Farsi `aiQuotaTitle/Body` banner plus disabled input
  (`canSend == false`); `Retry-After` preserved on the failure.
- Error mapping: 404 resets the id with `aiConversationReset`; 422/500
  map to Farsi via `failure.resolvedCode`; backend English never shown.

## Problems / warnings
- `docs/engineering/mobile/` still has reports only for F00–F02; F03
  and F05 commits exist without reports and the tree is dirty with
  uncommitted F06/F07 work. F08 touches only its own files; the dirty
  files from other tasks were left alone and are NOT part of this
  commit.
- Full `flutter test` has the 2 pre-existing records failures above;
  F08 adds no failure.
- `flutter analyze` full-project infos are pre-existing and untouched.

## Decisions
1. **Memory-only conversation state.** The contract allows a local
   cache for offline reading, but the task says not to store chat text
   unless the contract says so — so bubbles + id live in the
   controller only, nothing on disk, nothing in logs.
2. **Omit `context.include`.** Sharing nothing beyond the message text
   is the most private default; allow-listed context can come later
   with explicit UX consent.
3. **Frozen A3 message shape.** Only `{conversation_id, message}` is
   sent; A9 additive fields (`intent/model/reply/range`) are out of
   scope for this backend-contract screen.
4. **Calm unavailable + quota states.** `available:false` hides chat
   entirely; 429 latches a disabled input with a clear Farsi
   next-day message instead of a retry loop.
5. **Fixed disclaimer, never a banner.** `aiDisclaimer` is a plain
   caption under the input: general information, not a doctor.

## Scope
F08 only: repository, controller, AI tab, Farsi strings, tests, this
report. No backend changes, no AI SDK, no next task. Stopping here.

## Git
- Commit: `F08: ai chat` — only the F08 files listed above.
- Build output stays git-ignored.
