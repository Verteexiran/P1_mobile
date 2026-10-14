/// F06 sync status card shown on the Home tab (compile-safe version for
/// F07 gates). Shows pending/rejected counts, last sync time and run
/// progress. Never throws; device details arrive in the full F06 task.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/sync/sync_controller.dart';
import 'package:test_p1/core/features/sync/sync_engine.dart';
import 'package:test_p1/core/features/sync/sync_providers.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_progress_bar.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The sync status card, shown on the home screen.
class SyncStatusCard extends ConsumerWidget {
  const SyncStatusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SyncState state = ref.watch(syncControllerProvider);
    final AppLocalizations l10n = context.l10n;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(l10n.syncDeviceStatus, style: AppTypeScale.bodyMedium),
              StatusPill(
                label: state.isRunning
                    ? l10n.syncSyncing
                    : l10n.syncDeviceStatusSynced,
                icon: state.isRunning
                    ? Icons.sync_outlined
                    : Icons.check_circle_outline,
                tone: state.isRunning ? StatusTone.primary : StatusTone.success,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (state.isRunning)
            AppProgressBar(
              value: state.progress / 100,
              semanticLabel: l10n.syncSyncing,
            )
          else if (state.summary != null &&
              state.summary!.step == SyncStep.complete)
            Text(l10n.syncSyncCompleted, style: AppTypeScale.small)
          else if (state.errorCode != null)
            Text(
              l10n.syncSyncError,
              style: AppTypeScale.small.copyWith(color: context.tokens.error),
            ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            state.lastSyncAt == null
                ? l10n.syncNeverSynced
                : JalaliDates.dateTime(state.lastSyncAt!.toUtc()),
            style: AppTypeScale.caption,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.syncPendingRecords(
              PersianNumbers.toPersian(state.pendingCount.toString()),
            ),
            style: AppTypeScale.small,
          ),
          Text(
            l10n.syncRejectedRecords(
              PersianNumbers.toPersian(state.rejectedCount.toString()),
            ),
            style: AppTypeScale.small,
          ),
        ],
      ),
    );
  }
}
