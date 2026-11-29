import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';

/// Stub: the full chart-and-history screen is written in a later step.
class MetricDetailScreen extends ConsumerWidget {
  const MetricDetailScreen({super.key, required this.metricType});

  final String metricType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppScaffold(
      title: metricType,
      body: const SizedBox.shrink(),
    );
  }
}