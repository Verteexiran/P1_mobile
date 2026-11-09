import 'package:flutter/material.dart';

import '../tokens.dart';

/// A timeline item displaying a labeled event with a time stamp.
/// Uses warm neutrals and respectful spacing for the timeline track.
class TimelineItem extends StatelessWidget {
  const TimelineItem({
    super.key,
    required this.time,
    required this.label,
    this.subtitle,
    this.isSelected = false,
    this.onTap,
  });

  /// The time stamp (e.g. "2:30 PM", "Yesterday").
  final String time;

  /// The main label/description of the timeline event.
  final String label;

  /// Optional supporting subtitle text.
  final String? subtitle;

  /// Whether this item is the selected/current one.
  final bool isSelected;

  /// Optional tap callback.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final Color accentColor = isSelected ? tokens.berry : tokens.outlineStrong;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Timeline dot/bullet
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(top: 4, bottom: 4),
              decoration: BoxDecoration(
                color: accentColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.md),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: AppTypeScale.body.copyWith(
                      color: tokens.text,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  if (subtitle != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle!,
                      style: AppTypeScale.small.copyWith(
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Time stamp
            Text(
              time,
              style: AppTypeScale.small.copyWith(
                color: tokens.textSubtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}