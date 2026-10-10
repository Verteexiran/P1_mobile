/// F08: DTOs for the frozen `GET /ai/status` + `POST /ai/messages` contract
/// (docs/api/ai.md, docs/api/mobile-contract.md rows 27/30).
///
/// Parsing is tolerant: unknown keys are ignored (ADR-0004 additive-only
/// v1), every missing value becomes a documented default. Display code
/// decides what "empty" means, never the DTO. No chat text is ever logged.
library;

/// Hard limits the app enforces client-side before sending.
class AiLimitsDto {
  const AiLimitsDto({
    required this.maxMessageChars,
    required this.maxMessagesPerDay,
    required this.maxConversationMessages,
  });

  factory AiLimitsDto.fromJson(Map<String, Object?> json) {
    return AiLimitsDto(
      maxMessageChars: (json['max_message_chars'] as num?)?.toInt() ?? 4000,
      maxMessagesPerDay: (json['max_messages_per_day'] as num?)?.toInt() ?? 100,
      maxConversationMessages:
          (json['max_conversation_messages'] as num?)?.toInt() ?? 200,
    );
  }

  final int maxMessageChars;
  final int maxMessagesPerDay;
  final int maxConversationMessages;

  static const AiLimitsDto defaults = AiLimitsDto(
    maxMessageChars: 4000,
    maxMessagesPerDay: 100,
    maxConversationMessages: 200,
  );
}

/// `GET /ai/status` response body (200).
class AiStatusDto {
  const AiStatusDto({
    required this.available,
    required this.capabilities,
    required this.limits,
  });

  factory AiStatusDto.fromJson(Map<String, Object?> json) {
    final List<String> caps = <String>[];
    final Object? raw = json['capabilities'];
    if (raw is List) {
      for (final Object? item in raw) {
        if (item is String && item.isNotEmpty) caps.add(item);
      }
    }
    return AiStatusDto(
      available: (json['available'] as bool?) ?? false,
      capabilities: caps,
      limits: json['limits'] is Map<String, Object?>
          ? AiLimitsDto.fromJson(json['limits']! as Map<String, Object?>)
          : AiLimitsDto.defaults,
    );
  }

  /// False means the AI tab shows the calm unavailable state.
  final bool available;

  /// Capability names (e.g. `chat`); provider/model stay unknown by design.
  final List<String> capabilities;
  final AiLimitsDto limits;
}

/// One stored assistant message returned by `POST /ai/messages`.
class AiChatMessageDto {
  const AiChatMessageDto({
    required this.id,
    required this.role,
    required this.content,
  });

  factory AiChatMessageDto.fromJson(Map<String, Object?> json) {
    return AiChatMessageDto(
      id: (json['id'] as num?)?.toInt() ?? 0,
      role: json['role'] as String? ?? 'assistant',
      content: json['content'] as String? ?? '',
    );
  }

  final int id;
  final String role;
  final String content;
}

/// `POST /ai/messages` response body (200).
class AiMessageResponseDto {
  const AiMessageResponseDto({
    required this.conversationId,
    required this.message,
    required this.finishReason,
  });

  factory AiMessageResponseDto.fromJson(Map<String, Object?> json) {
    return AiMessageResponseDto(
      conversationId: (json['conversation_id'] as num?)?.toInt() ?? 0,
      message: json['message'] is Map<String, Object?>
          ? AiChatMessageDto.fromJson(json['message']! as Map<String, Object?>)
          : const AiChatMessageDto(id: 0, role: 'assistant', content: ''),
      finishReason: json['finish_reason'] as String? ?? 'stop',
    );
  }

  final int conversationId;
  final AiChatMessageDto message;

  /// `stop | length | error` — callers switch with a default arm.
  final String finishReason;
}
