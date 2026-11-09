import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/theme/app_theme.dart';
import 'package:test_p1/core/theme/app_tokens.dart';
import 'package:test_p1/core/theme/app_type_scale.dart';
import 'package:test_p1/features/health/health_overview_controller.dart';
import 'package:test_p1/l10n/app_localizations.dart';

/// Two-column grid of white health metric cards for the Health Overview screen.
/// Uses subtle borders, consistent card heights, and navigation indicators.
class _HealthMetricsGrid extends ConsumerfulWidget {
  const _HealthMetricsGrid({super.key});

  @override
  ConsumerState<_HealthMetricsGrid> createState() =>
      _HealthMetricsGridState();
}

class _HealthMetricsGridState extends ConsumerState<_HealthMetricsGrid> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
        () => ref.read(healthOverviewControllerProvider.notifier).loadMetrics());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final List<HealthMetric> metrics =
        ref.watch(healthOverviewControllerProvider).metrics;

    return Container(
      margin: const EdgeInsets.all(AppSpacing.lg),
      child: MetricGrid(
        metrics: metrics
            .map((HealthMetric metric) => _MetricCardData(
                  label: metric.title,
                  value: metric.value,
                  unit: metric.unit,
                  status: metric.status,
                  metricType: metric.metricType,
                  onTap: _onMetricTap,
                ))
            .toList(),
        crossAxisCount: 2,
        childAspectRatio: 1.6,
      ),
    );
  }

  void _onMetricTap(HealthMetric metric) {
    // Navigate to detailed view for this metric
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Viewing ${metric.title} details'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Data model for a health metric card in the grid.
class _MetricCardData {
  final String label;
  final String value;
  final String? unit;
  final String? status;
  final String metricType;
  final VoidCallback onTap;

  _MetricCardData({
    required this.label,
    required this.value,
    required this.unit,
    required this.status,
    required this.metricType,
    required this.onTap,
  });
}