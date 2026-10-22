// F09: visual form of the new-report sheet.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/features/reports/report_dtos.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/reports/new_report_draft.dart';
import 'package:test_p1/features/reports/report_day_button.dart';
import 'package:test_p1/features/reports/report_status_view.dart';
import 'package:test_p1/features/reports/reports_state.dart';
import 'package:test_p1/features/reports/reports_controller.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Visual form driven by [NewReportDraft].
class NewReportForm extends ConsumerWidget {
  const NewReportForm({super.key, required this.draft});

  final NewReportDraft draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    final bool busy = ref.watch(
      reportsListControllerProvider.select(
        (ReportsListState s) => s.requesting,
      ),
    );
    // Report type options are always tappable in the new-report sheet.
    // The busy state is still used for the title field, range picker, and request button.
    const bool optionsBusy = false;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(l.reportNewTitle, style: AppTypeScale.h3),
            Text(l.reportNewKeyLabel, style: AppTypeScale.smallMedium),
            for (final String k in ReportKeys.all)
              _KeyRow(
                label: reportKeyLabel(l, k),
                selected: draft.reportKey == k,
                enabled: optionsBusy,
                onTap: () => draft.setKey(k),
              ),
            AppTextField(
              label: l.reportNewTitleLabel,
              hint: l.reportNewTitleHint,
              controller: draft.title,
              enabled: !busy,
            ),
            if (draft.reportKey == ReportKeys.custom)
              _Range(l: l, draft: draft, busy: busy),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                Expanded(
                  flex: 1,
                  child: AppButton(
                    label: l.reportNewCancel,
                    variant: AppButtonVariant.text,
                    expand: true,
                    onPressed: busy ? null : () => Navigator.of(context).pop(),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  flex: 1,
                  child: AppButton(
                    label: l.reportNewRequest,
                    semanticLabel: l.reportNewRequestSemantic,
                    icon: Icons.add,
                    isLoading: busy,
                    expand: true,
                    onPressed: busy
                        ? null
                        : () async {
                            final int? id = await draft.submit();
                            if (!context.mounted) return;
                            Navigator.of(context).pop();
                            if (id != null) {
                              context.go('${AppRoutes.reports}/$id');
                            }
                          },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Range extends ConsumerWidget {
  const _Range({required this.l, required this.draft, required this.busy});
  final AppLocalizations l;
  final NewReportDraft draft;
  final bool busy;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: AppSpacing.md),
        Row(
          children: <Widget>[
            Expanded(
              child: ReportDayButton(
                label: l.reportNewStart,
                value: draft.start == null
                    ? l.reportNewPickDate
                    : JalaliDates.date(draft.start!.toUtc()),
                onTap: busy ? null : () => _pick(context, ref, true),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: ReportDayButton(
                label: l.reportNewEnd,
                value: draft.end == null
                    ? l.reportNewPickDate
                    : JalaliDates.date(draft.end!.toUtc()),
                onTap: busy ? null : () => _pick(context, ref, false),
              ),
            ),
          ],
        ),
        if (draft.badWindow)
          Text(
            l.reportWindowError,
            style: AppTypeScale.caption.copyWith(color: context.tokens.error),
          ),
      ],
    );
  }

  Future<void> _pick(BuildContext context, WidgetRef ref, bool isStart) async {
    final DateTime now = DateTime.now();
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final DateTime? p = await showDatePicker(
      context: context,
      initialDate: (isStart ? draft.start : draft.end) ?? now,
      firstDate: DateTime.utc(now.year - 2),
      lastDate: DateTime.utc(now.year, now.month, now.day),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: buildAppTheme(isDarkMode: isDark),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (p == null) return;
    if (isStart) {
      draft.setStart(p);
    } else {
      draft.setEnd(p);
    }
  }
}

/// One selectable report kind: radio icon + Farsi label, 56px target.
class _KeyRow extends StatelessWidget {
  const _KeyRow({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(AppRadii.textField),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
        child: Row(
          children: <Widget>[
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              color: selected
                  ? context.tokens.primary
                  : context.tokens.textSubtle,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                style: AppTypeScale.small.copyWith(color: context.tokens.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
