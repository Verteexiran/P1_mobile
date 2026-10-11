/// F09: prominent limitations card shown above every report body.
library;

import 'package:flutter/material.dart';

import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The report's own `limitations` text, always visible above the body
/// (contract requirement). Berry-tinted card with a warning icon.
class ReportLimitationsCard extends StatelessWidget {
  const ReportLimitationsCard({
    super.key,
    required this.l,
    required this.items,
  });

  final AppLocalizations l;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.berrySoft,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(
          color: AppColors.berry.withValues(alpha: 0.45),
          width: AppSizes.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.warning_amber_outlined,
                color: AppColors.berry,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l.reportDetailLimitations,
                  style: AppTypeScale.smallMedium.copyWith(
                    color: AppColors.berry,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final String item in items)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('•  ', style: AppTypeScale.small),
                  Expanded(child: Text(item, style: AppTypeScale.small)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
