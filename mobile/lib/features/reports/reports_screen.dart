/// F09: reports tab — list with status pills + new-report sheet.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/reports/new_report_sheet.dart';
import 'package:test_p1/features/reports/report_row.dart';
import 'package:test_p1/features/reports/reports_controller.dart';
import 'package:test_p1/features/reports/reports_state.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The reports tab. Screens only read the controller (rule 3).
class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => ReportsScreenState();
}

class ReportsScreenState extends ConsumerState<ReportsScreen> {
  final ScrollController scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    scroll.addListener(_more);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(reportsListControllerProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void _more() {
    if (scroll.position.pixels >= scroll.position.maxScrollExtent - 200) {
      ref.read(reportsListControllerProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ReportsListState st = ref.watch(reportsListControllerProvider);
    return AppScaffold(
      title: l.reportsTitle,
      floatingActionButton: FloatingActionButton(
        onPressed: () => openNewReportSheet(context),
        tooltip: l.reportsNew,
        child: const Icon(Icons.add),
      ),
      body: _Body(l: l, st: st, scroll: scroll),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.l, required this.st, required this.scroll});

  final AppLocalizations l;
  final ReportsListState st;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ReportsListController ctrl = ref.read(
      reportsListControllerProvider.notifier,
    );
    if (st.loading && st.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (st.errorCode != null && st.items.isEmpty) {
      return FriendlyError(
        title: l.errorTitle,
        message: _msg(st.errorCode!),
        onRetry: ctrl.refresh,
        retryLabel: l.reportsRetry,
      );
    }
    if (st.items.isEmpty) {
      return EmptyState(
        icon: Icons.description_outlined,
        title: l.reportsEmptyTitle,
        message: l.reportsEmptyBody,
        action: AppButton(
          label: l.reportsNew,
          icon: Icons.add,
          expand: false,
          onPressed: () => openNewReportSheet(context),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: ctrl.refresh,
      child: ListView.builder(
        controller: scroll,
        itemCount: st.items.length + 1,
        itemBuilder: (BuildContext c, int i) {
          if (i == 0 && st.offline) {
            return const _OfflineRow();
          }
          final int index = st.offline ? i - 1 : i;
          if (index < 0 || index >= st.items.length) {
            return const SizedBox.shrink();
          }
          final meta = st.items[index];
          return ReportRow(
            l: l,
            meta: meta,
            onLongPress: () => _showDeleteSheet(c, ref, meta.id),
          );
        },
      ),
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

  void _showDeleteSheet(BuildContext context, WidgetRef ref, int id) {
    final AppLocalizations ll = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.tokens.surfaceElevated,
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: context.tokens.error,
                ),
                title: Text(
                  ll.reportDeleteAction,
                  style: TextStyle(color: context.tokens.error, fontSize: 16),
                ),
                minVerticalPadding: 16,
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDelete(context, ref, id);
                },
              ),
              ListTile(
                title: Text(
                  ll.reportDeleteCancel,
                  style: const TextStyle(fontSize: 16),
                ),
                minVerticalPadding: 16,
                onTap: () => Navigator.pop(ctx),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    int id,
  ) async {
    final AppLocalizations ll = context.l10n;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(ll.reportDeleteConfirmTitle),
        content: Text(ll.reportDeleteConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ll.reportDeleteCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ll.reportDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(reportsListControllerProvider.notifier).deleteReport(id);
    }
  }
}

class _OfflineRow extends ConsumerWidget {
  const _OfflineRow();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: StatusPill(
        label: l.reportsOffline,
        icon: Icons.cloud_off_outlined,
        tone: StatusTone.neutral,
      ),
    );
  }
}
