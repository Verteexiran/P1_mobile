import 'package:flutter/material.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/reports/presentation/weekly_report_screen.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Reports tab: lists the weekly report and opens it on tap.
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
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext _) => const WeeklyReportScreen(),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}