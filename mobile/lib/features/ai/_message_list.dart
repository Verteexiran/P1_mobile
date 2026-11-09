import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/design_system/tokens.dart';

import 'insight_models.dart';

/// Message list with user and assistant bubbles.
class _MessageList extends ConsumerWidget {
  final ScrollController scroll;

  const _MessageList({required this.scroll});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final AiChatState state = ref.watch(aiChatControllerProvider);

    if (state.messages.isEmpty) {
      return _EmptyStateMessage();
    }

    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.all(16),
      itemCount: state.messages.length,
      itemBuilder: (context, index) {
        final AiBubble bubble = state.messages[index];
        return _MessageBubble(bubble: bubble, tokens: tokens);
      },
    );
  }
}

/// Empty state when no messages yet.
class _EmptyStateMessage extends StatelessWidget {
  const _EmptyStateMessage();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Start by sending a message below',
          style: AppTypeScale.bodyMedium.copyWith(
            color: tokens.textMuted,
          ),
        ),
      ),
    );
  }
}

/// Individual message bubble.
class _MessageBubble extends StatelessWidget {
  final AiBubble bubble;
  final AppThemeTokens tokens;

  const _MessageBubble({required this.bubble, required this.tokens});

  @override
  Widget build(BuildContext context) {
    final bool isUser = bubble.role == AiBubbleRole.user;

    // Determine colors based on bubble role
    Color bubbleColor = isUser
        ? tokens.primary // user: forest green
        : tokens.berry; // assistant: purple

    Color textColor = isUser
        ? tokens.background // user: white
        : tokens.berrySoft; // assistant: light purple

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(16),
            child: Text(
              bubble.text,
              style: AppTypeScale.bodySmall.copyWith(
                color: textColor,
                height: 1.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}