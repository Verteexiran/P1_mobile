import 'package:flutter/material.dart';

import '../tokens.dart';

/// An insight card displaying a key insight with supporting detail.
/// Visually distinct from ordinary health cards using purple accent.
class InsightCard extends StatelessWidget {
  const InsightCard({
    super.key,
    required this.title,
    required this insight,
    this.trailingIcon,
    this.onTap,
  });

  /// The insight title/label (e.g. "Sleep quality improved").
  final String title;

  /// The insight description/detail text.
  final String insight;

  /// Optional trailing icon (e.g. arrow up/down).
  final Widget? trailingIcon;

  /// Optional tap callback.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;

    return Card(
      color: tokens.surface,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Purple accent left bar
            Container(
              width: 4,
              height: double.infinity,
              decoration: BoxDecoration(
                color: tokens.berry, // purple accent
                borderRadius: BorderRadius.only(
                  left: Radius.circular(AppRadii.sm),
                  right: Radius.circular(AppRadii.sm),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: AppTypeScale.bodyMedium.copyWith(
                      color: tokens.berry,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    insight,
                    style: AppTypeScale.bodySmall.copyWith(
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            if (trailingIcon != null) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              trailingIcon!,
            ],
          ],
        ),
      ),
    );
  }
}