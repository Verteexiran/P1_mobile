import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/app_shell.dart';
import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/core/features/sync/sync_lifecycle.dart';
import 'package:test_p1/core/network/providers.dart';
import 'package:test_p1/core/theme/theme_controller.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/loading_state.dart';
import 'package:test_p1/design_system/components/error_state.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/providers.dart';
import 'package:test_p1/features/reports/data/weekly_report_loader.dart';
import 'package:test_p1/features/reports/domain/weekly_report.dart';
import 'package:test_p1/l10n/l10n.dart';

class WeeklyReportScreen extends ConsumerStatefulWidget {
  const WeeklyReportScreen({super.key});
  @override
  ConsumerState<WeeklyReportScreen> createState() => _WeeklyReportScreenState();
}

class _WeeklyReportScreenState extends ConsumerState<WeeklyReportScreen> {
  WeeklyReportLoadOutcome? _outcome;
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final outcome = await WeeklyReportLoadOutcome.loadWeeklyReport(
      now: DateTime.now(),
      ref: ref,
    );
    if (!mounted) return;
    setState(() => _outcome = outcome);
  }

  Future<void> _retry() async {
    setState(() => _showError = false);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    // ignore: unused_local_variable
    final l10n = context.l10n;

    // ---- Loading
    if (_outcome == null) {
      return const LoadingState();
    }

    // ---- Error
    if (_outcome!.hasError) {
      return ErrorState(
        title: l10n.errorTitle,
        message: _outcome!.error!,
        retryLabel: l10n.errorRetry,
        onRetry: _retry,
      );
    }

    // ---- No records
    if (_outcome!.report.reason == 'no_records') {
      return _NoRecordsCard(l10n.noRecords);
    }

    // ---- No metric blocks
    if (_outcome!.report.reason == 'no_metric_blocks') {
      return _NoMetricBlocksCard(l10n.noMetricBlocks);
    }

    // ---- Success
    return _WeeklyReportContent(
      outcome: _outcome!,
      tokens: Theme.of(context).extension<AppThemeTokens>()!,
      l10n: l10n,
    );
  }
}

class _NoRecordsCard extends StatelessWidget {
  final String reasonTitle;
  const _NoRecordsCard(this.reasonTitle);
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return const Center(child: Text('no records placeholder'));
  }
}

class _NoMetricBlocksCard extends StatelessWidget {
  final String reasonTitle;
  const _NoMetricBlocksCard(this.reasonTitle);
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return const Center(child: Text('no metric blocks placeholder'));
  }
}

class _WeeklyReportContent extends ConsumerWidget {
  final WeeklyReportLoadOutcome outcome;
  final AppThemeTokens tokens;
  final AppLocalizations l10n;
  const _WeeklyReportContent({
    required this.outcome,
    required this.tokens,
    required this.l10n,
  });
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Center(child: Text('weekly content'));
  }
}