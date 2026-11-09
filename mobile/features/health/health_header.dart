import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/theme/app_theme.dart';
import 'package:test_p1/core/theme/app_tokens.dart';
import 'package:test_p1/core/theme/app_type_scale.dart';
import 'package:test_p1/l10n/app_localizations.dart';

/// Health header with Persian page title and updated-time subtitle.
class _HealthHeader extends StatelessWidget {
  final HealthOverviewState state;

  const _HealthHeader({
    required this.state,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = context.l10n;

    return Container(
      color: tokens.background, // #F5F2EB warm ivory
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Persian page title
          Text(
            l10n.healthOverview,
            style: AppTypeScale.h2.copyWith(
              color: tokens.primary, // #104D43 forest green
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),

          // Updated-time subtitle
          Row(
            children: <Widget>[
              const Icon(
                Icons.access_time_outlined,
                size: 16,
                color: Color(0xFFA6ADA8), // textSubtle
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                state.updatedAt,
                style: AppTypeScale.bodySmall.copyWith(
                  color: tokens.textSubtle, // #A6ADA8
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}