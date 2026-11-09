import 'package:flutter/material.dart';

import '../tokens.dart';

/// A single profile menu item with leading icon/avatar and trailing chevron.
/// Supports semantic coloring for selected/disabled states.
class ProfileMenuItem extends StatelessWidget {
  const ProfileMenuItem({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.subtitle,
    this.onTap,
    this.enabled = true,
    this.tone = StatusTone.neutral,
  });

  /// The menu item title text.
  final String title;

  /// Optional leading widget (icon or avatar).
  final Widget? leading;

  /// Optional trailing widget (e.g. chevron, switch).
  final Widget? trailing;

  /// Optional subtitle text.
  final String? subtitle;

  /// Tap callback when pressed.
  final VoidCallback? onTap;

  /// Whether the item is enabled.
  final bool enabled;

  /// The tone/semantic color for the item.
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final ({Color foreground, Color background}) palette = switch (tone) {
      StatusTone.neutral => (
        foreground: tokens.text,
        background: tokens.surface,
      ),
      StatusTone.primary => (
        foreground: tokens.primary,
        background: tokens.primarySoft,
      ),
      StatusTone.success => (
        foreground: tokens.success,
        background: tokens.successSoft,
      ),
      StatusTone.gentleError => (
        foreground: tokens.error,
        background: tokens.errorSoft,
      ),
      StatusTone.berry => (
        foreground: tokens.berry,
        background: tokens.berrySoft,
      ),
    };

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: <Widget>[
            // Leading icon/avatar
            if (leading != null) ...<Widget>[
              leading!,
              const SizedBox(width: AppSpacing.md),
            ] else ...<Widget>[
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: palette.background.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                center: true,
                child: Icon(
                  Icons.person_outline,
                  size: 20,
                  color: palette.foreground.withValues(alpha: 0.4),
                ),
              ),
            ],

            const Spacer(),

            // Title and subtitle
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  title,
                  style: AppTypeScale.body.copyWith(
                    color: palette.foreground,
                  ),
                ),
                if (subtitle != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle!,
                    style: AppTypeScale.small.copyWith(
                      color: palette.foreground.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ],
            ),

            // Trailing chevron
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: palette.foreground.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }
}