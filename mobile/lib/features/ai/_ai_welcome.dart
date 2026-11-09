import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'insight_models.dart';

/// Purple-themed hero section for the AI welcome area.
class _AiWelcome extends StatelessWidget {
  const _AiWelcome();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.berry, // #8172D2
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // AI identity icon
          Icon(
            Icons.smart_toy_outlined,
            color: tokens.berrySoft, // #E9E5FA
            size: 40,
          ),
          const SizedBox(height: 12),

          // Large Persian welcome heading
          Text(
            'Welcome to your AI assistant',
            style: AppTypeScale.headlineMedium.copyWith(
              color: tokens.berrySoft,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),

          const SizedBox(height: 8),

          // Short explanation of what the assistant can help with
          Text(
            'I can help you track metrics, set reminders, and answer general health questions — not as medical advice, but as general information.',
            style: AppTypeScale.bodyMedium.copyWith(
              color: tokens.berrySoft,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}