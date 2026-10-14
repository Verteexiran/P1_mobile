/// F07 readiness card for the Home tab: the 0–100 score with confidence and
/// coverage, or an honest "insufficient data" / "no records yet" state.
/// Never renders a diagnosis — it shows the server's numbers as-is.
library;

import 'package:flutter/material.dart';

import 'package:test_p1/core/features/analytics/analytics_dtos.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/l10n/l10n.dart';

class ReadinessCard extends StatelessWidget {
  const ReadinessCard({super.key, required this.state});

  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ReadinessSnapshot? snapshot = state.readiness;
    final ReadinessResult readiness =
        snapshot?.readiness ?? ReadinessResult.empty;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.favorite_outline, color: context.tokens.primary),
              const SizedBox(width: AppSpacing.sm),
              Text(
                l.dashReadinessTitle,
                style: AppTypeScale.bodyMedium.copyWith(
                  color: context.tokens.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (state.loading && snapshot == null)
            Text(l.dashLoading, style: AppTypeScale.small)
          else if (state.noRecords && snapshot == null)
            _NoRecords()
          else if (readiness.insufficientData || readiness.score == null)
            _Insufficient(readiness: readiness)
          else
            _Score(readiness: readiness),
        ],
      ),
    );
  }
}

/// Whole scores print bare; fractions keep one decimal (the contract has 4
/// rounded digits, the card shows the readable form).
String _scoreText(AppLocalizations l, double value) {
  final String text = value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);
  return PersianNumbers.toPersian(text);
}

String _confidenceLabel(AppLocalizations l, String level) {
  return switch (level) {
    'low' => l.dashConfidenceLow,
    'medium' => l.dashConfidenceMedium,
    'high' => l.dashConfidenceHigh,
    _ => l.dashConfidenceNone,
  };
}

String _componentLabel(AppLocalizations l, String key) {
  return switch (key) {
    'sleep' => l.dashCompSleep,
    'resting_heart_rate' => l.dashCompRestingHeartRate,
    'activity_balance' => l.dashCompActivityBalance,
    'hrv' => l.dashCompHrv,
    'recovery' => l.dashCompRecovery,
    'completeness' => l.dashCompCompleteness,
    _ => key,
  };
}

/// A neutral "missing component" chip: icon + Farsi word — colour is never
/// the only signal.
class _MissingChip extends StatelessWidget {
  const _MissingChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: context.tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        border: Border.all(color: context.tokens.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.remove_circle_outline,
            size: 14,
            color: context.tokens.textSubtle,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTypeScale.caption.copyWith(
              color: context.tokens.text,
            ),
          ),
        ],
      ),
    );
  }
}

/// The account has no records at all (404): an invitation, not an error.
class _NoRecords extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.dashNoRecordsTitle, style: AppTypeScale.smallMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(l.dashNoRecordsBody, style: AppTypeScale.small),
      ],
    );
  }
}

/// Score withheld by the server: say so, and list what to record next.
class _Insufficient extends StatelessWidget {
  const _Insufficient({required this.readiness});

  final ReadinessResult readiness;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(l.dashInsufficientTitle, style: AppTypeScale.smallMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(l.dashInsufficientBody, style: AppTypeScale.small),
        if (readiness.missingComponents.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          Text(l.dashMissingTitle, style: AppTypeScale.caption),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: readiness.missingComponents
                .map(
                  (String key) => _MissingChip(label: _componentLabel(l, key)),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}

/// The computed score with confidence, coverage and any missing pieces.
class _Score extends StatelessWidget {
  const _Score({required this.readiness});

  final ReadinessResult readiness;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final double? score = readiness.score;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Text(
              score == null ? '—' : _scoreText(l, score),
              style: AppTypeScale.h1.copyWith(color: context.tokens.primary),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              l.dashOutOf,
              style: AppTypeScale.small.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${l.dashConfidence}: ${_confidenceLabel(l, readiness.confidence.level)}',
          style: AppTypeScale.small.copyWith(color: context.tokens.text),
        ),
        if (readiness.coverage.expected > 0) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${l.dashCoverage}: ${l.dashCoverageValue(PersianNumbers.toPersian(readiness.coverage.observed.toString()), PersianNumbers.toPersian(readiness.coverage.expected.toString()))}',
            style: AppTypeScale.caption.copyWith(
              color: context.tokens.textMuted,
            ),
          ),
        ],
        if (readiness.missingComponents.isNotEmpty) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          Text(
            l.dashMissingTitle,
            style: AppTypeScale.caption.copyWith(
              color: context.tokens.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: readiness.missingComponents
                .map(
                  (String key) => _MissingChip(label: _componentLabel(l, key)),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}
