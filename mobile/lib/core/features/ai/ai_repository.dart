/// F08: thin bindings over [ApiClient] for the two frozen AI endpoints
/// (`GET /ai/status`, `POST /ai/messages`; docs/api/ai.md).
///
/// Every call returns an [ApiResult] and never throws; identity rides on
/// the bearer token — no user_id is ever sent, and unknown JSON keys are
/// ignored by the DTOs. Chat text is never logged and never persisted to
/// disk here; conversation state (the id) lives in the controller.
library;

import 'package:test_p1/core/features/ai/ai_dtos.dart';
import 'package:test_p1/core/network/api_client.dart';

/// The frozen `/ai` surface the AI tab renders.
class AiRepository {
  const AiRepository({required this.client});

  final ApiClient client;

  /// `GET /ai/status` — capability probe. Call before offering chat.
  Future<ApiResult<AiStatusDto>> status() async {
    final ApiResult<Map<String, Object?>> result = await client.getJson(
      '/ai/status',
    );
    return result.map(AiStatusDto.fromJson);
  }

  /// `POST /ai/messages` — send one user message, receive the stored
  /// assistant reply. [conversationId] null starts a new conversation;
  /// the response returns the id to reuse. `context` is omitted on
  /// purpose: nothing beyond the message text is shared (docs/api/ai.md).
  Future<ApiResult<AiMessageResponseDto>> sendMessage({
    required int? conversationId,
    required String message,
  }) async {
    final Map<String, Object?> body = <String, Object?>{
      'conversation_id': conversationId,
      'message': message,
    };
    final ApiResult<Map<String, Object?>> result = await client.postJson(
      '/ai/messages',
      data: body,
    );
    return result.map(AiMessageResponseDto.fromJson);
  }
}
