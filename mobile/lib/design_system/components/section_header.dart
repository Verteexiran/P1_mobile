import 'package:flutter/material.dart';

import '../tokens.dart';

/// A section header with a title and optional trailing action.
/// Uses warm typography and respects Persian RTL rendering.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.separation = AppSpacing.xl,
  });

  /// Already-localized section title.
  final String title;

  /// Optional trailing widget (e.g. "See all" button).
  final Widget? trailing;

  /// Space between title and trailing widget.
  final double separation;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: AppTypeScale.h4.copyWith(
                color: tokens.text,
              ),
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            trailing!,
          ],
        ],
      ),
    );
  }
}