/// F09: one row of the reports list.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/features/reports/report_dtos.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/reports/report_status_view.dart';
import 'package:test_p1/l10n/l10n.dart';

/// One tappable report row: title, kind, status pill, Jalali date.
class ReportRow extends StatelessWidget {
  const ReportRow({
    super.key,
    required this.l,
    required this.meta,
    this.onLongPress,
  });

  final AppLocalizations l;
  final ReportMetadataDto meta;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    String when = meta.updatedAt;
    try {
      when = JalaliDates.fromIso(meta.updatedAt);
    } catch (_) {
      // Keep the raw stamp when it is not ISO.
    }
    return Semantics(
      hint: l.reportDeleteSemantic,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: AppCard(
          onTap: () => context.go('${AppRoutes.reports}/${meta.id}'),
          onLongPress: () {
            HapticFeedback.mediumImpact();
            onLongPress?.call();
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                meta.title.isEmpty ? meta.key : meta.title,
                style: AppTypeScale.smallMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(reportKeyLabel(l, meta.key), style: AppTypeScale.caption),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  StatusPill(
                    label: reportStatusLabel(l, meta.status),
                    icon: reportStatusIcon(meta.status),
                    tone: reportStatusTone(meta.status),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      when,
                      style: AppTypeScale.caption.copyWith(
                        color: context.tokens.textMuted,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_back_ios,
                    size: 16,
                    color: context.tokens.textSubtle,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
