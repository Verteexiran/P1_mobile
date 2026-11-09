import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/theme/app_theme.dart';
import 'package:test_p1/core/theme/app_tokens.dart';
import 'package:test_p1/core/theme/app_type_scale.dart';
import 'package:test_p1/l10n/app_localizations.dart';

/// Large Persian-styled header with date, greeting, and profile avatar.
/// Uses warm ivory background (#F5F2EB), forest-green accents (#104D43),
/// and sage supporting surface (#E2EFEB).
class _LargePersianHeader extends StatelessWidget {
  final AppThemeTokens tokens;

  const _LargePersianHeader({
    required this.tokens,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Container(
      color: tokens.background, // #F5F2EB warm ivory
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Persian date and profile avatar row
          Row(
            children: <Widget>[
              // Persian date
              Text(
                l10n.farsiDateToday,
                style: AppTypeScale.h4.copyWith(
                  color: tokens.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              // Profile avatar with action
              InkWell(
                borderRadius: BorderRadius.circular(AppRadii.pill),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: tokens.surfaceSecondary, // #E2EFEB sage
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: const Icon(
                    Icons.person_outlined,
                    size: 20,
                    color: Color(0xFF5A7A7A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Personalized greeting
          Text(
            l10n.goodMorning,
            style: AppTypeScale.h2.copyWith(
              color: tokens.primary, // #104D43 forest green
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          // Short supporting text
          Text(
            l10n.welcomeBack,
            style: AppTypeScale.bodyMedium.copyWith(
              color: tokens.textMuted, // #71817C
            ),
          ),
        ],
      ),
    );
  }
}