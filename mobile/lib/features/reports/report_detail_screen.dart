/// F09: report detail — Markdown body, limitations first, not-ready/offline.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:test_p1/core/features/reports/report_dtos.dart';
import 'package:test_p1/core/features/reports/report_status.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/features/reports/report_detail_controller.dart';
import 'package:test_p1/features/reports/report_detail_state.dart';
import 'package:test_p1/features/reports/report_ready_body.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Detail screen for one report id. Handles not-ready and offline.
class ReportDetailScreen extends ConsumerStatefulWidget {
  const ReportDetailScreen({super.key, required this.reportId});

  final int reportId;

  @override
  ConsumerState<ReportDetailScreen> createState() => ReportDetailScreenState();
}

class ReportDetailScreenState extends ConsumerState<ReportDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(reportDetailControllerProvider.notifier).load(widget.reportId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ReportDetailState st = ref.watch(reportDetailControllerProvider);
    final ReportDetailController ctrl = ref.read(
      reportDetailControllerProvider.notifier,
    );
    return AppScaffold(
      title: st.report?.title ?? l.reportsTitle,
      leading: IconButton(
        icon: const Icon(Icons.arrow_forward),
        onPressed: () => context.pop(),
      ),
      body: _Body(l: l, st: st, onRetry: () => ctrl.load(widget.reportId)),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.l, required this.st, required this.onRetry});

  final AppLocalizations l;
  final ReportDetailState st;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (st.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (st.errorCode != null && st.report == null) {
      return FriendlyError(
        title: l.errorTitle,
        message: _msg(st.errorCode!),
        onRetry: onRetry,
        retryLabel: l.reportsRetry,
      );
    }
    final ReportReadDto? r = st.report;
    if (r == null) {
      return EmptyState(
        icon: Icons.description_outlined,
        title: l.reportsEmptyTitle,
        message: l.reportsEmptyBody,
      );
    }
    if (st.notReady || r.body == null) {
      return _NotReady(l: l, onRetry: onRetry);
    }
    if (r.status == ReportStatus.failed) {
      return _Failed(l: l, reportKey: r.key);
    }
    return ReportReadyBody(
      l: l,
      report: r,
      fromCache: st.fromCache,
      offline: st.offline,
    );
  }

  String _msg(String code) {
    return switch (code) {
      'network' => l.errorNetwork,
      'timeout' => l.errorTimeout,
      'offline' => l.errorOffline,
      'not_found' => l.errorNotFound,
      'validation_error' => l.errorValidation,
      'unauthorized' => l.errorUnauthorized,
      'forbidden' => l.errorForbidden,
      'conflict' => l.errorConflict,
      'rate_limited' => l.errorRateLimited,
      'internal_error' => l.errorServer,
      _ => l.errorUnknown,
    };
  }
}

class _NotReady extends StatelessWidget {
  const _NotReady({required this.l, required this.onRetry});
  final AppLocalizations l;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.hourglass_empty,
      title: l.reportDetailNotReadyTitle,
      message: l.reportDetailNotReadyBody,
      action: AppButton(
        label: l.reportsRetry,
        icon: Icons.refresh,
        expand: false,
        onPressed: onRetry,
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.l, required this.reportKey});
  final AppLocalizations l;
  final String reportKey;
  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.error_outline,
      title: l.reportDetailFailedTitle,
      message: l.reportDetailFailedBody,
      action: AppButton(
        label: l.reportDetailRetryRequest,
        icon: Icons.refresh,
        expand: false,
        onPressed: () => context.pop(),
      ),
    );
  }
}
