/// F09: ready-report body (limitations first, then Markdown).
library;

import 'package:flutter/material.dart';

import 'package:test_p1/core/features/reports/report_dtos.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/reports/report_limitations_card.dart';
import 'package:test_p1/features/reports/report_markdown.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Scrollable ready body: offline chip, limitations card, Markdown.
class ReportReadyBody extends StatelessWidget {
  const ReportReadyBody({
    super.key,
    required this.l,
    required this.report,
    required this.fromCache,
    required this.offline,
  });

  final AppLocalizations l;
  final ReportReadDto report;
  final bool fromCache;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      children: <Widget>[
        if (fromCache || offline)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: StatusPill(
              label: l.reportDetailOffline,
              icon: Icons.cloud_off_outlined,
              tone: StatusTone.neutral,
            ),
          ),
        ReportLimitationsCard(l: l, items: report.limitations),
        const SizedBox(height: AppSpacing.md),
        ReportMarkdown(data: report.body ?? ''),
      ],
    );
  }
}
