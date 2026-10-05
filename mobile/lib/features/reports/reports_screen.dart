import 'package:flutter/material.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Placeholder for the Reports tab.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.reportsTitle,
      body: EmptyState(
        icon: Icons.description_outlined,
        title: context.l10n.reportsEmptyTitle,
        message: context.l10n.reportsEmptyBody,
      ),
    );
  }
}
