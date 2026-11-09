import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/theme/app_theme.dart';
import 'package:test_p1/core/theme/app_tokens.dart';
import 'package:test_p1/core/theme/app_type_scale.dart';
import 'package:test_p1/l10n/app_localizations.dart';

/// Daily summary card with forest-green prominence and gold quick-action.
/// Uses primary color #104D43 for the card, accent gold #D2AD69 for the
/// quick-action element, and white/pale-sage text.
class DailySummaryCard extends StatelessWidget {
  final SummaryResponse? summary;
  final VoidCallback onQuickAction;

  const DailySummaryCard({
    required this.summary,
    required this.onQuickAction,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    // Build a short daily summary from the analytics data
    final String summaryText = summary != null
        ? _buildSummaryText(summary!)
        : l10n.noSummaryAvailable;

    return Container(
      margin: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.primary, // #104D43 forest green
        borderRadius: BorderRadius.circular(AppRadii.largeCard), // 24 dp
        boxShadow: [
          BoxShadow(
            color: tokens.primarySoft.withOpacity(0.15), // sage glow
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Large summary heading + gold quick-action
            Row(
              children: <Widget>[
                Text(
                  l10n.dailySummary,
                  style: AppTypeScale.h4.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                // Small gold circular quick-action element
                InkWell(
                  onTap: onQuickAction,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: tokens.accentGold, // #D2AD69 gold
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: const Icon(
                      Icons.today_outlined,
                      size: 16,
                      color: Color(0xFF104D43),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Short supporting description / daily health summary
            Text(
              summaryText,
              style: AppTypeScale.bodyMedium.copyWith(
                color: Colors.white70,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _buildSummaryText(SummaryResponse summary) {
    if (summary.metrics.isEmpty) {
      return l10n.noMetricsData;
    }

    // Show the first metric with a value as a quick summary
    for (final metric in summary.metrics) {
      if (metric.avg != null) {
        final unit = metric.unit ?? '';
        return '${l10n.average}: ${metric.avg!.toStringAsFixed(1)} $unit';
      }
      if (metric.count > 0) {
        return '${l10n.recordCount}: ${metric.count} ${l10n.readings}';
      }
    }

    // Fallback: show record count
    return '${l10n.totalRecords}: ${summary.recordCount}';
  }
}