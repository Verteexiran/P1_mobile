import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'insight_models.dart';

/// Header with Persian heading, subtitle, and notification action.
class _InsightHeader extends StatelessWidget {
  const _InsightHeader();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.insightsHeading,
          style: AppTypeScale.headlineSmall.copyWith(
            color: tokens.text,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l.insightsSubtitle,
          style: AppTypeScale.bodyMedium.copyWith(
            color: tokens.textMuted,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 16),
        _NotificationToggle(),
      ],
    );
  }
}

/// Notification toggle button.
class _NotificationToggle extends StatelessWidget {
  const _NotificationToggle();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: tokens.outline,
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.notifications_none_outlined,
            size: 16,
            color: tokens.textSubtle,
          ),
          const SizedBox(width: 6),
          Text(
            'Notifications',
            style: AppTypeScale.bodySmall.copyWith(
              color: tokens.text,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}