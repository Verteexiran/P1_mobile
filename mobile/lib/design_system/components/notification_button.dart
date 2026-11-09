import 'package:flutter/material.dart';

import '../tokens.dart';

/// A notification button with badge count indicator.
/// Uses forest-green primary and supports badges for unread count.
class NotificationButton extends StatelessWidget {
  const NotificationButton({
    super.key,
    required this.icon,
    this.label,
    this.badgeCount,
    this.onPressed,
    this.badged = true,
  });

  /// The notification icon.
  final IconData icon;

  /// Optional label text (e.g. "Notifications").
  final String? label;

  /// The badge count. Set to 0 or null to hide badge.
  final int? badgeCount;

  /// Tap callback.
  final VoidCallback? onPressed;

  /// Whether to show the badge (true by default, set false for no badge).
  final bool badged;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;

    // Calculate badge count to display
    final displayCount = badgeCount ?? 0;
    final showBadge = badged && displayCount > 0;
    final badgeNum = displayCount > 99 ? '99+' : displayCount.toString();

    return Tooltip(
      message: label ?? 'Notifications',
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          AppButton(
            variant: AppButtonVariant.secondary,
            onPressed: onPressed,
            expand: false,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 20, color: tokens.textSubtle),
                if (label != null) ...<Widget>[
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    label!,
                    style: AppTypeScale.bodySmall.copyWith(
                      color: tokens.text,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showBadge)
            Positioned(
              right: -6,
              top: -6,
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: tokens.error,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: tokens.background, width: 2),
                ),
                constraints: const BoxConstraints(
                  minWidth: 16,
                  minHeight: 16,
                ),
                child: Text(
                  badgeNum,
                  style: AppTypeScale.caption.copyWith(
                    color: tokens.background,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );
  }
}