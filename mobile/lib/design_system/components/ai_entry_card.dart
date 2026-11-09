import 'package:flutter/material.dart';

import '../tokens.dart';

/// An AI entry card distinguished by purple accent and minimal design.
/// No unnecessary gradients - solid purple accent bar on the left.
class AIEntryCard extends StatelessWidget {
  const AIEntryCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
  });

  /// The AI entry title (e.g. "AI Analysis Results").
  final String title;

  /// The AI entry subtitle/detail.
  final String subtitle;

  /// Optional leading icon or avatar.
  final Widget? leading;

  /// Optional trailing widget (e.g. expand arrow).
  final Widget? trailing;

  /// Optional tap callback.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;

    return Card(
      color: tokens.surface,
      elevation: 0.5,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: <Widget>[
            // Purple accent left bar - distinguishes from ordinary health cards
            Container(
              width: 4,
              height: double.infinity,
              decoration: BoxDecoration(
                color: tokens.berry, // purple accent
                borderRadius: const BorderRadius.only(
                  left: const Radius.circular(AppRadii.smallControl),
                  right: const Radius.circular(AppRadii.smallControl),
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
                    subtitle,
                    style: AppTypeScale.bodySmall.copyWith(
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            if (trailing != null) ...<Widget>[
              const SizedBox(width: AppSpacing.sm),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}