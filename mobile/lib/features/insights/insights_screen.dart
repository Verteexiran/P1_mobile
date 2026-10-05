import 'package:flutter/material.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Placeholder for the Insights tab.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.insightsTitle,
      body: EmptyState(
        icon: Icons.insights_outlined,
        title: context.l10n.insightsEmptyTitle,
        message: context.l10n.insightsEmptyBody,
      ),
    );
  }
}
