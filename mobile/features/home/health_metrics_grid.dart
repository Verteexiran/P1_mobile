import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/theme/app_theme.dart';
import 'package:test_p1/core/theme/app_tokens.dart';
import 'package:test_p1/core/theme/app_type_scale.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/app_localizations.dart';

/// Two-column grid of white health metric cards.
/// Uses subtle borders, consistent card heights, and pale-sage icon containers.
class HealthMetricsGrid extends StatelessWidget {
  final List<HealthRecordLocal?> latestValues;
  final List<String> kDashboardMetrics;

  const HealthMetricsGrid({
    required this.latestValues,
    required this.kDashboardMetrics,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    // Build metric card data from latest local values
    final List<MetricCardData> metrics = kDashboardMetrics.map((String metricType) {
      final record = latestValues.firstWhere(
        (record) => record.metricType == metricType,
        orElse: () => HealthRecordLocal(
          metricType: metricType,
          valueNum: null,
          valueText: l10n.noData,
          measuredAt: DateTime.now(),
        ),
      );

      // Map metric type to display label and unit
      final String label;
      final String? unit;
      final String? status;
      final IconData? icon;

      switch (metricType) {
        case 'heart_rate':
          label = l10n.heartRate;
          unit = l10n.bpm;
          icon = Icons.favorite_outlined;
          status = _statusForValue(record.valueNum);
          break;
        case 'blood_pressure':
          label = l10n.bloodPressure;
          unit = l10n.mmHg;
          icon = Icons.psychology_outlined;
          status = _statusForValue(record.valueNum);
          break;
        case 'glucose':
          label = l10n.glucose;
          unit = l10n.mgDL;
          icon = Icons.trending_up_outlined;
          status = _statusForValue(record.valueNum);
          break;
        case 'weight':
          label = l10n.weight;
          unit = l10n.kg;
          icon = Icons.scale_outlined;
          status = _statusForValue(record.valueNum);
          break;
        case 'spo2':
          label = l10n.spo2;
          unit = l10n.percent;
          icon = Icons.fiber_manual_outlined;
          status = _statusForValue(record.valueNum);
          break;
        case 'temperature':
          label = l10n.temperature;
          unit = l10n.celsius;
          icon = Icons.thermostat_outlined;
          status = _statusForValue(record.valueNum);
          break;
        default:
          label = metricType;
          unit = null;
          icon = null;
          status = null;
      }

      return MetricCardData(
        label: label,
        value: record.valueNum != null
            ? record.valueNum!.toStringAsFixed(1)
            : l10n.noData,
        unit: unit,
        status: status,
        icon: icon,
        iconColor: tokens.primary, // #104D43 forest green
      );
    }).toList();

    return Container(
      margin: const EdgeInsets.all(AppSpacing.lg),
      child: MetricGrid(
        metrics: metrics,
        crossAxisCount: 2,
        childAspectRatio: 1.5,
      ),
    );
  }

  String? _statusForValue(double? value) {
    if (value == null) return l10n.noData;
    if (value < 60) return l10n.low;
    if (value > 100) return l10n.high;
    return l10n.normal;
  }
}