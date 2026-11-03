import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/features/reports/data/weekly_report_loader.dart';
import 'package:test_p1/features/reports/domain/weekly_report.dart';
import 'package:test_p1/l10n/gen/app_localizations.dart';

/// The weekly report, loaded once and re-loaded on retry.
final FutureProvider<WeeklyReportResult> weeklyReportProvider =
    FutureProvider<WeeklyReportResult>((Ref ref) => loadWeeklyReport(ref));

class WeeklyReportScreen extends ConsumerWidget {
  const WeeklyReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<WeeklyReportResult> report =
        ref.watch(weeklyReportProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.weeklyReportTitle)),
      body: report.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => _ErrorView(
          title: l10n.weeklyReportErrorTitle,
          body: l10n.weeklyReportErrorBody,
          retryLabel: l10n.weeklyReportErrorRetry,
          onRetry: () => ref.invalidate(weeklyReportProvider),
        ),
        data: (WeeklyReportResult result) =>
            _ReportView(report: result, l10n: l10n),
      ),
    );
  }
}

class _ReportView extends StatelessWidget {
  const _ReportView({required this.report, required this.l10n});

  final WeeklyReportResult report;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final DateTime end = DateTime.now().toUtc();
    final DateTime start = end.subtract(const Duration(days: 7));
    final int recordCount = report.blocks
        .fold<int>(0, (int sum, WeeklyMetricBlock b) => sum + b.count);

    final List<Widget> children = <Widget>[
      Text(
        '${l10n.weeklyReportPeriod} ${JalaliDates.date(start)} — ${JalaliDates.date(end)}',
        textDirection: TextDirection.rtl,
      ),
      Text(
        '${l10n.weeklyReportRecordCount} $recordCount',
        textDirection: TextDirection.rtl,
      ),
      Text(
        '${l10n.weeklyReportMetricCount} ${report.blocks.length}',
        textDirection: TextDirection.rtl,
      ),
      const SizedBox(height: 16),
    ];

    for (final WeeklyLimitation limit in report.limitations) {
      if (limit.code == 'coverage_partial') {
        children.add(Text(
          l10n.weeklyReportCoveragePartial(
              '${limit.percent ?? report.coveragePercent}'),
          textDirection: TextDirection.rtl,
        ));
      } else if (limit.code == 'informational_only') {
        children.add(Text(
          l10n.weeklyReportInformational,
          textDirection: TextDirection.rtl,
        ));
      }
    }

    if (report.reason == 'no_records') {
      children.add(_ReasonCard(
        title: l10n.weeklyReportNoRecordsTitle,
        body: l10n.weeklyReportNoRecordsBody,
      ));
    } else if (report.reason == 'no_metric_blocks') {
      children.add(_ReasonCard(
        title: l10n.weeklyReportNoMetricBlocksTitle,
        body: l10n.weeklyReportNoMetricBlocksBody,
      ));
    } else {
      for (final WeeklyMetricBlock block in report.blocks) {
        children.add(_MetricCard(block: block, l10n: l10n));
      }
    }

    children.add(const SizedBox(height: 24));
    children.add(Text(
      l10n.weeklyReportDisclaimer,
      textDirection: TextDirection.rtl,
    ));

    return ListView(padding: const EdgeInsets.all(16), children: children);
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.block, required this.l10n});

  final WeeklyMetricBlock block;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text(metricDisplayName(l10n, block.metricType),
                textDirection: TextDirection.rtl),
            Text('${block.count} ${block.unit}',
                textDirection: TextDirection.rtl),
            Text(block.latestDisplay, textDirection: TextDirection.rtl),
          ],
        ),
      ),
    );
  }
}

class _ReasonCard extends StatelessWidget {
  const _ReasonCard({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text(title, textDirection: TextDirection.rtl),
            Text(body, textDirection: TextDirection.rtl),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.title,
    required this.body,
    required this.retryLabel,
    required this.onRetry,
  });

  final String title;
  final String body;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(title, textDirection: TextDirection.rtl),
            Text(body, textDirection: TextDirection.rtl),
            const SizedBox(height: 16),
            SizedBox(
              height: 56,
              child: FilledButton(onPressed: onRetry, child: Text(retryLabel)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Farsi display name for a metric key. Unknown keys get a generic label.
String metricDisplayName(AppLocalizations l10n, String metricType) {
  switch (metricType) {
    case 'heart_rate':
      return l10n.metricHeartRate;
    case 'blood_pressure':
      return l10n.metricBloodPressure;
    case 'glucose':
      return l10n.metricGlucose;
    case 'spo2':
      return l10n.metricSpo2;
    case 'temperature':
      return l10n.metricTemperature;
    case 'weight':
      return l10n.metricWeight;
    case 'steps':
      return l10n.metricSteps;
    case 'sleep':
      return l10n.metricSleep;
    default:
      return l10n.metricUnknown;
  }
}