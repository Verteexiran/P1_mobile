import 'package:flutter/material.dart';

import '../tokens.dart';
import 'app_button.dart';

/// The one way this app shows a problem: a coral soft box with an icon,
/// a Farsi sentence, and a retry action.
///
/// The tone is "let's try again", never "failure". The backend's English
/// message is never shown; the caller passes an already-localized sentence.
class FriendlyError extends StatelessWidget {
  const FriendlyError({
    super.key,
    required this.title,
    required this.message,
    this.onRetry,
    this.retryLabel,
  });

  /// Already-localized strings.
  final String title;
  final String message;

  /// Omitted when there is nothing to retry.
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.errorSoft,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(
          color: tokens.error.withValues(alpha: 0.45),
          width: AppSizes.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.info_outline, color: tokens.error, size: 24),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: AppTypeScale.bodyMedium.copyWith(
                        color: tokens.error,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      message,
                      style: AppTypeScale.small.copyWith(
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (onRetry != null && retryLabel != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: retryLabel!,
              onPressed: onRetry,
              variant: AppButtonVariant.text,
              expand: false,
              icon: Icons.refresh,
            ),
          ],
        ],
      ),
    );
  }
}
