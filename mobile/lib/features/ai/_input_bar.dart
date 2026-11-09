import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'insight_models.dart';

/// Input bar with text field and send button.
class _InputBar extends StatelessWidget {
  final TextEditingController input;
  final VoidCallback onSend;
  final bool enabled;
  final bool sending;
  final AppThemeTokens tokens;

  const _InputBar({
    required this.input,
    required this.onSend,
    required this.enabled,
    required this.sending,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          // Message input field
          Expanded(
            child: TextField(
              controller: input,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) {
                if (enabled && !sending) onSend();
              },
              style: AppTypeScale.bodySmall.copyWith(
                color: enabled ? tokens.text : tokens.disabled,
              ),
              cursorColor: tokens.primary,
              decoration: InputDecoration(
                hintText: 'Type a message...',
                filled: true,
                fillColor: tokens.surfaceSunken,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Send button
          Material(
            color: enabled && !sending ? tokens.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: enabled && !sending ? onSend : null,
              child: SizedBox(
                width: 56,
                height: 56,
                child: Center(
                  child: sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.send_outlined,
                          size: 28,
                          color: Color(0xFFFFFFFF),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}