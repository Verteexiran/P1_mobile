import 'package:flutter/material.dart';

import '../tokens.dart';

/// A card displaying a trend chart with sparkline and metrics.
/// Uses the app's purple accent for AI-related trends and warm neutrals.
class TrendChartCard extends StatelessWidget {
  const TrendChartCard({
    super.key,
    required this.title,
    required this.values,
    this.unit,
    this.onTap,
  });

  /// The chart title (e.g. "Heart Rate Trend").
  final String title;

  /// The list of data values for the sparkline.
  final List<double> values;

  /// The unit suffix (e.g. "bpm"). Optional.
  final String? unit;

  /// Optional tap callback.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final List<Color> trendColors = _getTrendColors();

    return Card(
      color: tokens.surface,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Title row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  title,
                  style: AppTypeScale.bodyMedium.copyWith(
                    color: tokens.text,
                  ),
                ),
                if (onTap != null)
                  InkWell(
                    onTap: onTap,
                    child: Text(
                      'View details',
                      style: AppTypeScale.caption.copyWith(
                        color: tokens.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),

            // Sparkline chart
            SizedBox(
              height: 80,
              child: CustomPaint(
                painter: _TrendChartPainter(values: values, colors: trendColors),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),

            // Metrics row
            Row(
              children: <Widget>[
                _TrendMetric(
                  label: 'Min',
                  value: _computeMin(values),
                  color: tokens.textMuted,
                ),
                const Spacer(),
                _TrendMetric(
                  label: 'Max',
                  value: _computeMax(values),
                  color: tokens.textMuted,
                ),
                const Spacer(),
                _TrendMetric(
                  label: 'Avg',
                  value: _computeAvg(values),
                  color: tokens.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Color> _getTrendColors() {
    // Use purple accent for AI/trend charts to distinguish from ordinary health cards
    final Color primaryAccent = tokens.berry; // purple #8172D2
    return [
      primaryAccent.withValues(alpha: 0.3),
      primaryAccent.withValues(alpha: 0.1),
    ];
  }

  double _computeMin(List<double> values) => values.isEmpty ? 0 : values.reduce(min);
  double _computeMax(List<double> values) => values.isEmpty ? 0 : values.reduce(max);
  double _computeAvg(List<double> values) {
    if (values.isEmpty) return 0;
    final double sum = values.reduce((a, b) => a + b);
    return sum / values.length;
  }
}

/// Small metric widget inside [TrendChartCard].
class _TrendMetric extends StatelessWidget {
  const _TrendMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final dynamic value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label: $value',
      style: AppTypeScale.small.copyWith(
        color: color,
      ),
    );
  }
}