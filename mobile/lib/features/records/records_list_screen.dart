import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/home/sync_status_card.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/records_catalog.dart';
import 'package:test_p1/features/records/records_list_controller.dart';
import 'package:test_p1/l10n/l10n.dart';

/// F05: paged, fully offline list of the signed-in owner's local records.
/// Widgets never touch SQL directly; every read goes through
/// [recordsListControllerProvider] (rules layering).
class RecordsListScreen extends ConsumerStatefulWidget {
  const RecordsListScreen({super.key});

  @override
  ConsumerState<RecordsListScreen> createState() => _RecordsListScreenState();
}

class _RecordsListScreenState extends ConsumerState<RecordsListScreen> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Infinite scroll: near the end, ask for the next page.
  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
      ref.read(recordsListControllerProvider.notifier).loadMore();
    }
  }

  String _metricLabel(AppLocalizations l, String key) {
    switch (key) {
      case 'heart_rate':
        return l.metricHeartRate;
      case 'blood_pressure':
        return l.metricBloodPressure;
      case 'glucose':
        return l.metricGlucose;
      case 'weight':
        return l.metricWeight;
      case 'spo2':
        return l.metricSpo2;
      case 'temperature':
        return l.metricTemperature;
      case 'steps':
        return l.metricSteps;
      case 'sleep':
        return l.metricSleep;
      default:
        return key;
    }
  }

  /// `120/80` for blood pressure, plain number otherwise, Persian digits.
  String _valueText(HealthRecordLocal r) {
    if (r.valueNum != null) {
      if (r.metricType == 'sleep') {
        final int total = r.valueNum!.round();
        final int h = total ~/ 60;
        final int m = total % 60;
        return '$h ساعت و $m دقیقه'.replaceAllMapped(
          RegExp(r'\d+'),
          (m) => PersianNumbers.toPersian(m.group(0)!),
        );
      }
      final String primary = _num(r.valueNum!);
      if (r.metricType == 'blood_pressure' && r.valueNumSecondary != null) {
        return '$primary/${_num(r.valueNumSecondary!)}';
      }
      return primary;
    }
    return r.valueText ?? '';
  }

  String _num(double v) {
    final String s = v == v.roundToDouble()
        ? v.toInt().toString()
        : v.toString();
    return PersianNumbers.toPersian(s);
  }

  /// Insertion-ordered groups keyed by Jalali day, preserving the
  /// controller's measured_at DESC ordering.
  Map<String, List<HealthRecordLocal>> _groupByDay(
    List<HealthRecordLocal> items,
  ) {
    final Map<String, List<HealthRecordLocal>> out =
        <String, List<HealthRecordLocal>>{};
    for (final HealthRecordLocal r in items) {
      out
          .putIfAbsent(
            JalaliDates.date(r.measuredAtUtc),
            () => <HealthRecordLocal>[],
          )
          .add(r);
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final RecordsListState st = ref.watch(recordsListControllerProvider);
    final int recordCount = st.items.length;

    return AppScaffold(
      showAppBar: true,
      title: l.records,
      leading: null,
      actions: [
        // Filter/action buttons could go here
        if (recordCount > 0)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: Text(
              '$recordCount ${l.recordsOf}',
              style: AppTypeScale.caption.copyWith(
                color: context.tokens.textSubtle,
              ),
            ),
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(AppSizes.borderWidth),
        child: Container(
          height: AppSizes.borderWidth,
          color: context.tokens.outline,
        ),
      ),
    );
  }

  Widget _body(AppLocalizations l, RecordsListState st) {
    final int recordCount = st.items.length;
      return EmptyState(
        icon: Icons.error_outline,
        title: l.recordsEmptyTitle,
        message: l.recordsErrorSaveFailed,
        action: AppButton(
          label: l.recordsApply,
          expand: false,
          onPressed: () =>
              ref.read(recordsListControllerProvider.notifier).refresh(),
        ),
      );
    }
    if (st.loading && st.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (st.items.isEmpty) {
      return EmptyState(
        icon: Icons.favorite_outline,
        title: l.recordsEmptyTitle,
        message: l.recordsEmptyBody,
        action: AppButton(
          label: l.recordsAddFirst,
          icon: Icons.add,
          onPressed: () => context.push(AppRoutes.recordsNew),
        ),
      );
    }
    final Map<String, List<HealthRecordLocal>> groups = _groupByDay(st.items);
    final List<String> days = groups.keys.toList(growable: false);
    return RefreshIndicator(
      onRefresh: () =>
          ref.read(recordsListControllerProvider.notifier).refresh(),
      child: ListView.builder(
        controller: _scroll,
        itemCount: days.length + (st.hasMore ? 1 : 0),
        itemBuilder: (BuildContext context, int index) {
          if (index >= days.length) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final String day = days[index];
          return _DaySection(
            day: day,
            rows: groups[day]!,
            metricLabel: (String key) => _metricLabel(l, key),
            valueText: _valueText,
            pendingLabel: l.statusPending,
            syncedLabel: l.statusSynced,
            rejectedLabel: l.syncRejected,
            rejectReason: (String? code) => syncRejectLabel(l, code),
          );
        },
      ),
    );
  }

  /// Bottom sheet with the metric filter; source/date filters stay in the
  /// controller API for a later screen.
  void _openFilter(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final RecordsListState st = ref.read(recordsListControllerProvider);
    String? picked = st.metric;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.tokens.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadii.modal),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  l.recordsFilter,
                  style: AppTypeScale.h3.copyWith(
                    color: sheetContext.tokens.text,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                StatefulBuilder(
                  builder:
                      (
                        BuildContext ctx,
                        void Function(void Function()) setSheet,
                      ) {
                        return DropdownButtonFormField<String?>(
                          initialValue: picked,
                          dropdownColor: ctx.tokens.surfaceElevated,
                          decoration: InputDecoration(
                            labelText: l.recordsMetric,
                            filled: true,
                            fillColor: ctx.tokens.surfaceSunken,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadii.textField,
                              ),
                            ),
                          ),
                          items: <DropdownMenuItem<String?>>[
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text(l.recordsAllMetrics),
                            ),
                            for (final ManualMetric m in ManualMetrics.all)
                              DropdownMenuItem<String?>(
                                value: m.key,
                                child: Text(_metricLabel(l, m.key)),
                              ),
                          ],
                          onChanged: (String? v) => setSheet(() => picked = v),
                        );
                      },
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: AppButton(
                        label: l.authCancel,
                        variant: AppButtonVariant.text,
                        expand: false,
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ),
                    Expanded(
                      child: AppButton(
                        label: l.recordsApply,
                        expand: false,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          ref
                              .read(recordsListControllerProvider.notifier)
                              .applyFilters(metric: picked);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One Jalali day with its records, newest first.
class _DaySection extends StatelessWidget {
  const _DaySection({
    required this.day,
    required this.rows,
    required this.metricLabel,
    required this.valueText,
    required this.pendingLabel,
    required this.syncedLabel,
    required this.rejectedLabel,
    required this.rejectReason,
  });

  final String day;
  final List<HealthRecordLocal> rows;
  final String Function(String key) metricLabel;
  final String Function(HealthRecordLocal r) valueText;
  final String pendingLabel;
  final String syncedLabel;
  final String rejectedLabel;
  final String Function(String? code) rejectReason;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(
            top: AppSpacing.lg,
            bottom: AppSpacing.sm,
          ),
          child: Text(day, style: AppTypeScale.smallMedium),
        ),
        for (final HealthRecordLocal r in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          metricLabel(r.metricType),
                          style: AppTypeScale.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          r.unit == null ||
                                  r.unit!.isEmpty ||
                                  r.metricType == 'sleep'
                              ? valueText(r)
                              : '${valueText(r)} ${r.unit}',
                          style: AppTypeScale.small.copyWith(
                            color: context.tokens.textSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  if (r.syncState == SyncState.synced)
                    StatusPill(
                      label: syncedLabel,
                      icon: Icons.check_circle_outline,
                      tone: StatusTone.success,
                    )
                  else if (r.syncState == SyncState.rejected)
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: <Widget>[
                        StatusPill(
                          label: rejectedLabel,
                          icon: Icons.error_outline,
                          tone: StatusTone.gentleError,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xs),
                          child: Text(
                            rejectReason(r.syncRejectReason),
                            style: AppTypeScale.caption.copyWith(
                              color: context.tokens.error,
                            ),
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
                    )
                  else
                    StatusPill(label: pendingLabel, icon: Icons.schedule),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
