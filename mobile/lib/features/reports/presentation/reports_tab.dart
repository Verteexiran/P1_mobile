import 'package:flutter/material.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Placeholder screen for the new reports tab.
///
/// This is the shell entry point for the reports tab. It deliberately
/// contains no navigation, no calculation, and no data loading; the
/// weekly-report calculation lives in [weekly_report.dart] (separate task).
class ReportsTab extends StatelessWidget {
  const ReportsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppScaffold(
      title: l10n.reportsTitle,
      body: ListView(
        children: [
          const SizedBox(height: AppSpacing.md),
          ListTile(
            title: Text(l10n.weeklyReportItem, style: AppTypeScale.body),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
