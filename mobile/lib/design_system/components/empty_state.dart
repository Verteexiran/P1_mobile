import 'package:flutter/material.dart';

import '../tokens.dart';

/// The app's empty state: an icon and an inviting Farsi sentence.
///
/// There is no confetti, no mascot and no exclamation mark. The copy
/// says what will appear here and what to do next.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;

  /// Already-localized strings.
  final String title;
  final String message;

  /// An optional [AppButton] or link placed below the message.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal,
          vertical: AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: context.tokens.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: context.tokens.textSubtle),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTypeScale.h3.copyWith(color: context.tokens.text),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textSubtle,
              ),
            ),
            if (action != null) ...<Widget>[
              const SizedBox(height: AppSpacing.xl),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
