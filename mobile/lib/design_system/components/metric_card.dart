import 'package:flutter/material.dart';

import '../tokens.dart';

/// A metric card displaying a label, large value, unit, and optional status.
/// Uses the app's forest-green primary accent and warm neutral surface.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.status,
    this.icon,
    this.onTap,
    this.iconColor,
  });

  /// The metric label (e.g. "Heart Rate").
  final String label;

  /// The large metric value (e.g. "72").
  final String value;

  /// The unit suffix (e.g. "bpm"). Optional.
  final String? unit;

  /// Optional supporting status text (e.g. "normal", "high").
  final String? status;

  /// Optional icon displayed before the value.
  final IconData? icon;

  /// Optional icon color override.
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final Color iconCol = iconColor ?? tokens.primary;

    return Card(
      color: tokens.surface,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: <Widget>[
            // Icon container
            if (icon != null) ...<Widget>[
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Icon(icon, size: 20, color: iconCol),
              ),
              const SizedBox(width: AppSpacing.md),
            ],

            // Metric content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: AppTypeScale.bodySmall.copyWith(
                      color: tokens.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    value,
                    style: AppTypeScale.metricValue.copyWith(
                      color: tokens.text,
                    ),
                  ),
                  if (unit != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      unit!,
                      style: AppTypeScale.small.copyWith(
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                  if (status != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      status!,
                      style: AppTypeScale.small.copyWith(
                        color: tokens.textSubtle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}