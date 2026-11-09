import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'insight_models.dart';

/// Featured insight card with forest-green design.
class _FeaturedInsight extends StatelessWidget {
  final InsightFeatured featuredInsight;
  final AppThemeTokens tokens;

  const _FeaturedInsight({
    required this.featuredInsight,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            featuredInsight.iconData,
            color: Colors.white,
            size: 28,
          ),
          const SizedBox(height: 16),

          Text(
            featuredInsight.persianHeading,
            style: AppTypeScale.headlineMedium.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            featuredInsight.explanation,
            style: AppTypeScale.bodySmall.copyWith(
              color: Colors.white70,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  featuredInsight.metricValue,
                  style: AppTypeScale.bodyMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                featuredInsight.metricLabel,
                style: AppTypeScale.bodySmall.copyWith(
                  color: Colors.white60,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}