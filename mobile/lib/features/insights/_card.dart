import 'package:test_p1/design_system/tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'insight_models.dart';

/// Secondary white rounded insight card.
class _InsightCard extends StatelessWidget {
  final InsightCard card;
  final AppThemeTokens tokens;

  const _InsightCard({required this.card, required this.tokens});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: tokens.surface,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: tokens.outline,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Small icon with forest green accent
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: tokens.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                card.iconData,
                color: tokens.primary,
                size: 24,
              ),
            ),
            const SizedBox(height: 16),

            // Insight title (forest green)
            Text(
              card.title,
              style: AppTypeScale.bodyMedium.copyWith(
                color: tokens.text,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 4),

            // Short description (text muted)
            Text(
              card.description,
              style: AppTypeScale.bodySmall.copyWith(
                color: tokens.textMuted,
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(height: 4),

            // Optional measurement
            if (card.measurement.isNotEmpty)
              Text(
                card.measurement,
                style: AppTypeScale.caption.copyWith(
                  color: tokens.textSubtle,
                ),
              ),

            const Spacer(),

            // Optional action
            if (card.actionLabel.isNotEmpty)
              TextButton(
                onPressed: () {
                  // Navigate to details or show more
                },
                child: Text(
                  card.actionLabel,
                  style: AppTypeScale.caption.copyWith(
                    color: tokens.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}