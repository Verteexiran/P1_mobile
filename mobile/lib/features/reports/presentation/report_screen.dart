import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/reports/data/report_providers.dart';
import 'package:test_p1/features/reports/domain/report_period.dart';
import 'package:test_p1/features/reports/domain/report_summary.dart';
import 'package:test_p1/l10n/l10n.dart';

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  ReportPeriodType _periodType = ReportPeriodType.weekly;
  DateTime _anchor = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final AppThemeTokens tokens = context.tokens;
    final ReportQuery query = ReportQuery(
      periodType: _periodType,
      anchor: _anchor,
    );

    return Material(
      color: tokens.background,
      child: SafeArea(
        child: CustomScrollView(
          slivers: <Widget>[
            _buildHeader(l10n, tokens),
            _buildDateRange(l10n, tokens),
            SliverToBoxAdapter(
              child: _buildMetricCards(
                l10n,
                tokens,
                ref.watch(reportProvider(query)),
                query,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n, AppThemeTokens tokens) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              l10n.reportsTitle,
              style: AppTypeScale.h3.copyWith(color: tokens.text),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                for (final ReportPeriodType type in ReportPeriodType.values)
                  FilterChip(
                    selected: _periodType == type,
                    label: Text(_periodLabel(l10n, type)),
                    onSelected: (_) => setState(() {
                      _periodType = type;
                    }),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateRange(AppLocalizations l10n, AppThemeTokens tokens) {
    final ReportPeriod period = ReportPeriod.forDate(_periodType, _anchor);
    final ReportPeriod? next = period.next(DateTime.now());
    final String start = JalaliDates.date(period.start);
    final String end = JalaliDates.date(
      period.end.subtract(const Duration(days: 1)),
    );

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.md,
        ),
        child: Row(
          children: <Widget>[
            IconButton(
              tooltip: l10n.reportPeriodPrevious,
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              icon: const Icon(Icons.arrow_back),
              onPressed: () => setState(() {
                _anchor = period.previous().start.toLocal();
              }),
            ),
            Expanded(
              child: Text(
                l10n.reportPeriodRange(start, end),
                textAlign: TextAlign.center,
                style: AppTypeScale.bodyMedium.copyWith(color: tokens.text),
              ),
            ),
            IconButton(
              tooltip: l10n.reportPeriodNext,
              constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
              icon: const Icon(Icons.arrow_forward),
              onPressed: next == null
                  ? null
                  : () => setState(() {
                      _anchor = next.start.toLocal();
                    }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCards(
    AppLocalizations l10n,
    AppThemeTokens tokens,
    AsyncValue<ReportResult> result,
    ReportQuery query,
  ) {
    return result.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: <Widget>[
            Text(
              l10n.reportError,
              style: AppTypeScale.bodyMedium.copyWith(color: tokens.error),
            ),
            TextButton(
              onPressed: () => ref.invalidate(reportProvider(query)),
              child: Text(l10n.reportErrorRetry),
            ),
          ],
        ),
      ),
      data: (ReportResult report) {
        if (report.summaries.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Text(
              l10n.reportEmptyState,
              style: AppTypeScale.bodyMedium.copyWith(color: tokens.textMuted),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.xl,
            0,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            children: <Widget>[
              for (final MetricSummary summary in report.summaries)
                _metricCard(l10n, tokens, summary),
            ],
          ),
        );
      },
    );
  }

  Widget _metricCard(
    AppLocalizations l10n,
    AppThemeTokens tokens,
    MetricSummary summary,
  ) {
    final Color statusColor = switch (summary.status) {
      ReportStatus.green => tokens.success,
      ReportStatus.yellow => tokens.warning,
      ReportStatus.red => tokens.danger,
      ReportStatus.noData || ReportStatus.noStatus => tokens.textMuted,
    };
    final String statusLabel = switch (summary.status) {
      ReportStatus.green => l10n.statusNormal,
      ReportStatus.yellow => l10n.statusAttention,
      ReportStatus.red => l10n.statusOutOfRange,
      ReportStatus.noData || ReportStatus.noStatus => l10n.reportNoData,
    };
    final String value = summary.count == 0
        ? l10n.reportNoData
        : _formatMetricValue(summary);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: tokens.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _metricLabel(l10n, summary.metricKey),
                  style: AppTypeScale.bodyMedium.copyWith(color: tokens.text),
                ),
              ),
              Text(
                statusLabel,
                style: AppTypeScale.smallMedium.copyWith(color: statusColor),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${l10n.insightsAvg}: $value',
            style: AppTypeScale.small.copyWith(color: tokens.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${l10n.weeklyReportRecordCount} '
            '${PersianNumbers.toPersian(summary.count.toString())}',
            style: AppTypeScale.caption.copyWith(color: tokens.textSubtle),
          ),
        ],
      ),
    );
  }

  String _formatMetricValue(MetricSummary summary) {
    String format(double value) {
      final String decimal = value == value.roundToDouble()
          ? value.toInt().toString()
          : value.toStringAsFixed(1);
      return PersianNumbers.toPersian(decimal);
    }

    final String value =
        summary.metricKey == 'blood_pressure' &&
            summary.averageSecondary != null
        ? '${format(summary.average)}/${format(summary.averageSecondary!)}'
        : format(summary.average);
    return '$value ${summary.unit ?? ''}'.trim();
  }

  String _metricLabel(AppLocalizations l10n, String key) => switch (key) {
    'heart_rate' => l10n.metricHeartRate,
    'blood_pressure' => l10n.metricBloodPressure,
    'glucose' => l10n.metricGlucose,
    'spo2' => l10n.metricSpo2,
    'weight' => l10n.metricWeight,
    'steps' => l10n.metricSteps,
    'sleep' => l10n.metricSleep,
    'temperature' => l10n.metricTemperature,
    _ => l10n.metricUnknown,
  };

  String _periodLabel(AppLocalizations l10n, ReportPeriodType type) =>
      switch (type) {
        ReportPeriodType.weekly => l10n.reportPeriodWeekly,
        ReportPeriodType.monthly => l10n.reportPeriodMonthly,
        ReportPeriodType.yearly => l10n.reportPeriodYearly,
      };
}
