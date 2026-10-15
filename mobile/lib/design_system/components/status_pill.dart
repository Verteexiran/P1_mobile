import 'package:flutter/material.dart';

import '../tokens.dart';

/// The tone of a [StatusPill]. Color is never the only signal: every
/// status also carries an icon and a word.
enum StatusTone { neutral, primary, success, gentleError, berry }

/// A 999 px pill with an icon and a word, e.g. a sync or AI state.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.icon,
    this.tone = StatusTone.neutral,
  });

  /// Already-localized text.
  final String label;
  final IconData icon;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final ({Color foreground, Color background}) palette = switch (tone) {
      StatusTone.neutral => (
        foreground: tokens.textMuted,
        background: tokens.surfaceElevated,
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

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: palette.foreground.withValues(alpha: 0.35),
          width: AppSizes.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: palette.foreground),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypeScale.smallMedium.copyWith(
                color: palette.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
