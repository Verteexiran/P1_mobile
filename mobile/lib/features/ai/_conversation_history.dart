import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'insight_models.dart';

/// Clean list of previous conversations.
class _ConversationHistory extends StatelessWidget {
  const _ConversationHistory();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Conversations',
            style: AppTypeScale.bodyMedium.copyWith(
              color: tokens.text,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),

          // Placeholder for conversation list
          _ConversationItem(
            title: 'Yesterday with AI',
            preview: 'How are my vitals today?',
            date: '2 hours ago',
          ),
          _ConversationItem(
            title: '2 days ago',
            preview: 'What should I eat for dinner?',
            date: '5 days ago',
          ),
          _ConversationItem(
            title: 'Last week',
            preview: 'Can you summarize my sleep data?',
            date: '2 weeks ago',
          ),
        ],
      ),
    );
  }
}

/// One conversation history item.
class _ConversationItem extends StatelessWidget {
  final String title;
  final String preview;
  final String date;

  const _ConversationItem({
    required this.title,
    required this.preview,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Material(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            // Navigate to conversation
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Small icon
                Icon(
                  Icons.chat_outlined,
                  color: tokens.textSubtle,
                  size: 20,
                ),
                const SizedBox(width: 16),

                // Expanded text column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypeScale.bodySmall.copyWith(
                          color: tokens.text,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        preview,
                        style: AppTypeScale.caption.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),

                // Date/time
                Text(
                  date,
                  style: AppTypeScale.caption.copyWith(
                    color: tokens.textSubtle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}