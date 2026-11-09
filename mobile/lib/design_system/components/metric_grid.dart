import 'package:flutter/material.dart';

import '../tokens.dart';
import 'metric_card.dart';

/// A grid of metric cards arranged in a responsive layout.
/// Shows 2 columns on mobile, 3 columns on tablet, etc.
class MetricGrid extends StatelessWidget {
  const MetricGrid({
    super.key,
    required this.metrics,
    this.crossAxisCount,
    this.mainAxisSpacing = AppSpacing.md,
    this.crossAxisSpacing = AppSpacing.md,
    this.childAspectRatio,
  });

  /// List of metric data to display.
  final List<MetricCardData> metrics;

  /// Number of columns (default: 2 for mobile).
  final int? crossAxisCount;

  /// Space between items in the main axis (vertical).
  final double mainAxisSpacing;

  /// Space between items in the cross axis (horizontal).
  final double crossAxisSpacing;

  /// Aspect ratio for each card. If null, uses default ratio.
  final double? childAspectRatio;

  @override
  Widget build(BuildContext context) {
    final int columnCount = crossAxisCount ?? 2;
    final double defaultAspectRatio = childAspectRatio ?? 1.5;

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columnCount,
        mainExtent: defaultAspectRatio * (MediaQuery.of(context).size.width / columnCount - crossAxisSpacing) / 2,
        crossAxisSpacing: crossAxisSpacing,
        mainAxisSpacing: mainAxisSpacing,
      ),
      itemCount: metrics.length,
      itemBuilder: (context, index) {
        final data = metrics[index];
        return MetricCard(
          label: data.label,
          value: data.value,
          unit: data.unit,
          status: data.status,
          icon: data.icon,
          iconColor: data.iconColor,
        );
      },
    );
  }
}

/// Data model for [MetricGrid].
class MetricCardData {
  final String label;
  final String value;
  final String? unit;
  final String? status;
  final IconData? icon;
  final Color? iconColor;

  MetricCardData({
    required this.label,
    required this.value,
    this.unit,
    this.status,
    this.icon,
    this.iconColor,
  });
}