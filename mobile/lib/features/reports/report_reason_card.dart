/// F09: shown when a ready report carries no metric blocks, so the screen
/// never goes blank without explaining why.
library;

import 'dart:developer' as developer;

import 'package:flutter/material.dart';

import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Card explaining why a report has no per-metric blocks.
///
/// [reason] is the backend code (`payload.reason`). When it is null the app
/// shows the generic message and logs the missing field (never the raw code
/// or English text in the UI).
class ReportReasonCard extends StatelessWidget {
  const ReportReasonCard({
    super.key,
    required this.l,
    required this.reason,
  });

  final AppLocalizations l;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    if (reason == null) {
      // Backend sent no reason: generic message, logged (never in the UI).
      developer.log(
        'Report has no metric blocks but payload.reason is null.',
        name: 'report',
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: context.tokens.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(
          color: context.tokens.outline.withValues(alpha: 0.45),
          width: AppSizes.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _reasonMessage(l),
            style: AppTypeScale.small.copyWith(
              color: context.tokens.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  String _reasonMessage(AppLocalizations l) {
    return switch (reason) {
      'insufficient_samples' => l.reportReasonUnknown,
      'no_metric_blocks' => l.reportReasonNoMetricBlocks,
      _ => l.reportReasonUnknown,
    };
  }
}
