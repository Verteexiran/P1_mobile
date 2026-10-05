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
    final ({Color foreground, Color background}) palette = switch (tone) {
      StatusTone.neutral => (
        foreground: AppColors.textMuted,
        background: AppColors.surfaceElevated,
      ),
      StatusTone.primary => (
        foreground: AppColors.primary,
        background: AppColors.primarySoft,
      ),
      StatusTone.success => (
        foreground: AppColors.success,
        background: AppColors.successSoft,
      ),
      StatusTone.gentleError => (
        foreground: AppColors.error,
        background: AppColors.errorSoft,
      ),
      StatusTone.berry => (
        foreground: AppColors.berry,
        background: AppColors.berrySoft,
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
