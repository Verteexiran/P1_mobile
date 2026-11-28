/// F08 controller behind the AI chat tab (rule 3: screens only read
/// providers, never call the repository).
///
/// Flow: [loadStatus] runs `GET /ai/status` first; `available == false`
/// keeps the tab in the calm unavailable state. Otherwise the chat is
/// shown and [send] posts one message at a time, keeping the
/// conversation id per the contract. Daily quota (429) latches the
/// quota flag and disables the input; a 404 resets the id so the next
/// send starts a fresh thread. Chat text is never logged and never
/// written to disk — history is in-memory display state only.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/ai/ai_dtos.dart';
import 'package:test_p1/core/features/ai/ai_providers.dart';
import 'package:test_p1/core/features/ai/ai_repository.dart';
import 'package:test_p1/core/network/api_client.dart';

/// Which side of the conversation a bubble belongs to.
enum AiBubbleRole { user, assistant }

/// One row of the chat list. User rows are the local echo (the server
/// never echoes the user's own message); assistant rows are replies.
class AiBubble {
  const AiBubble({required this.role, required this.text});

  final AiBubbleRole role;
  final String text;
}

/// Lifecycle of the status gate.
enum AiGate { loading, unavailable, ready, failed }

/// Immutable UI state of the AI tab.
class AiChatState {
  const AiChatState({
    this.gate = AiGate.loading,
    this.messages = const <AiBubble>[],
    this.conversationId,
    this.sending = false,
    this.quotaExhausted = false,
    this.errorCode,
    this.offline = false,
    this.maxChars = 4000,
    this.tooLong = false,
  });

  final AiGate gate;
  final List<AiBubble> messages;
  final int? conversationId;

  /// One message in flight; the input and send button are disabled.
  final bool sending;

  /// Latched on 429: input stays disabled with the quota message.
  final bool quotaExhausted;

  /// A backend error code (from ADR-0001) or null.
  final String? errorCode;

  /// Last failure was a transport problem; bubbles stay on screen.
  final bool offline;

  /// Client-side cap from `GET /ai/status` limits.
  final int maxChars;

  /// The last send was rejected for exceeding [maxChars].
  final bool tooLong;

  /// Input is usable only when ready, idle and not quota-blocked.
  bool get canSend => gate == AiGate.ready && !sending && !quotaExhausted;

  AiChatState copyWith({
    AiGate? gate,
    List<AiBubble>? messages,
    int? Function()? conversationId,
    bool? sending,
    bool? quotaExhausted,
    String? Function()? errorCode,
    bool? offline,
    int? maxChars,
    bool? tooLong,
  }) {
    return AiChatState(
      gate: gate ?? this.gate,
      messages: messages ?? this.messages,
      conversationId: conversationId != null
          ? conversationId()
          : this.conversationId,
      sending: sending ?? this.sending,
      quotaExhausted: quotaExhausted ?? this.quotaExhausted,
      errorCode: errorCode != null ? errorCode() : this.errorCode,
      offline: offline ?? this.offline,
      maxChars: maxChars ?? this.maxChars,
      tooLong: tooLong ?? this.tooLong,
    );
  }
}

/// Controller behind the AI chat tab.
class AiChatController extends Notifier<AiChatState> {
  @override
  AiChatState build() => const AiChatState();

  /// Runs the status gate. Must be called before offering chat.
  Future<void> loadStatus() async {
    state = state.copyWith(
      gate: AiGate.loading,
      offline: false,
      errorCode: () => null,
    );
    final AiRepository repo = ref.read(aiRepositoryProvider);
    final ApiResult<AiStatusDto> result = await repo.status();
    switch (result) {
      case ApiOk<AiStatusDto>(:final AiStatusDto data):
        if (!data.available) {
          state = state.copyWith(gate: AiGate.unavailable);
        } else {
          final int cap = data.limits.maxMessageChars <= 0
              ? 4000
              : data.limits.maxMessageChars;
          state = state.copyWith(gate: AiGate.ready, maxChars: cap);
        }
      case ApiErr<AiStatusDto>(:final AppFailure failure):
        if (_isOffline(failure)) {
          state = state.copyWith(
            gate: AiGate.failed,
            offline: true,
            errorCode: () => null,
          );
        } else {
          state = state.copyWith(
            gate: AiGate.failed,
            offline: false,
            errorCode: () => failure.resolvedCode,
          );
        }
    }
  }

  /// Sends one message. Empty text is ignored; over-limit text sets
  /// the too-long flag without a network call.
  Future<void> send(String raw) async {
    final String text = raw.trim();
    if (text.isEmpty || !state.canSend) return;
    if (text.length > state.maxChars) {
      state = state.copyWith(tooLong: true, errorCode: () => null);
      return;
    }
    state = state.copyWith(
      sending: true,
      tooLong: false,
      offline: false,
      errorCode: () => null,
      messages: <AiBubble>[
        ...state.messages,
        AiBubble(role: AiBubbleRole.user, text: text),
      ],
    );
    final AiRepository repo = ref.read(aiRepositoryProvider);
    final ApiResult<AiMessageResponseDto> result = await repo.sendMessage(
      conversationId: state.conversationId,
      message: text,
    );
    switch (result) {
      case ApiOk<AiMessageResponseDto>(:final AiMessageResponseDto data):
        state = state.copyWith(
          sending: false,
          conversationId: () => data.conversationId,
          messages: <AiBubble>[
            ...state.messages,
            AiBubble(role: AiBubbleRole.assistant, text: data.message.content),
          ],
        );
      case ApiErr<AiMessageResponseDto>(:final AppFailure failure):
        if (_isOffline(failure)) {
          state = state.copyWith(sending: false, offline: true);
        } else if (failure.resolvedCode == AppErrorCode.rateLimited) {
          state = state.copyWith(
            sending: false,
            quotaExhausted: true,
            errorCode: () => failure.resolvedCode,
          );
        } else if (failure.resolvedCode == AppErrorCode.notFound) {
          state = state.copyWith(
            sending: false,
            conversationId: () => null,
            errorCode: () => failure.resolvedCode,
          );
        } else {
          state = state.copyWith(
            sending: false,
            errorCode: () => failure.resolvedCode,
          );
        }
    }
  }

  /// Clears the transient inline error.
  void clearError() {
    state = state.copyWith(errorCode: () => null, tooLong: false);
  }

  static bool _isOffline(AppFailure failure) {
    return switch (failure.resolvedCode) {
      AppErrorCode.network ||
      AppErrorCode.timeout ||
      AppErrorCode.offline => true,
      _ => false,
    };
  }
}

/// The single AI chat provider.
final NotifierProvider<AiChatController, AiChatState> aiChatControllerProvider =
    NotifierProvider<AiChatController, AiChatState>(AiChatController.new);
