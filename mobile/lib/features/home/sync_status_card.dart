/// Sync card shown on Home directly under the gauges section.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/sync/sync_controller.dart';
import 'package:test_p1/core/features/sync/sync_engine.dart';
import 'package:test_p1/core/features/sync/sync_providers.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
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
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.syncCardTitle,
                  style: AppTypeScale.h4,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusPill(
                label: state.isRunning
                    ? l10n.syncSyncing
                    : l10n.syncDeviceConnected,
                icon: state.isRunning
                    ? Icons.sync_outlined
                    : Icons.link_outlined,
                tone: state.isRunning ? StatusTone.primary : StatusTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (state.isRunning)
            AppProgressBar(
              value: state.progress / 100,
              semanticLabel: l10n.syncSyncing,
            )
          else if (state.summary != null &&
              state.summary!.step == SyncStep.complete)
            _CompletedLine(summary: state.summary!),
          if (!state.signedIn) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            _NoteLine(text: l10n.syncSignedOut, icon: Icons.login_outlined),
          ] else if (state.offline) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            _NoteLine(text: l10n.syncOffline, icon: Icons.cloud_off_outlined),
          ],
          if (state.errorCode != null && !state.isRunning) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.syncSyncError,
              style: AppTypeScale.smallMedium.copyWith(
                color: context.tokens.error,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              AppFailure.fromCode(state.errorCode!).message(l10n),
              style: AppTypeScale.small,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            state.lastSyncAt == null
                ? '${l10n.syncLastUpload}: ${l10n.syncNeverSynced}'
                : '${l10n.syncLastUpload}: '
                      '${JalaliDates.dateTime(state.lastSyncAt!.toUtc())}',
            style: AppTypeScale.caption,
          ),
          const SizedBox(height: AppSpacing.xs),
          if (state.pendingCount == 0 && state.rejectedCount == 0)
            Text(l10n.syncAllSynced, style: AppTypeScale.small)
          else ...<Widget>[
            Text(
              l10n.syncPendingRecords(
                PersianNumbers.toPersian(state.pendingCount.toString()),
              ),
              style: AppTypeScale.small,
            ),
            if (state.rejectedCount > 0)
              Text(
                l10n.syncRejectedRecords(
                  PersianNumbers.toPersian(state.rejectedCount.toString()),
                ),
                style: AppTypeScale.small.copyWith(color: context.tokens.error),
              ),
          ],
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: l10n.syncNow,
            icon: Icons.sync_outlined,
            isLoading: state.isRunning,
            onPressed: state.isRunning
                ? null
                : () => ref
                      .read(syncControllerProvider.notifier)
                      .run(trigger: SyncRunTrigger.manual),
          ),
          if (state.errorCode != null && !state.isRunning) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: l10n.syncSyncErrorRetry,
              icon: Icons.refresh,
              variant: AppButtonVariant.secondary,
              onPressed: () => ref
                  .read(syncControllerProvider.notifier)
                  .run(trigger: SyncRunTrigger.manual),
            ),
          ],
        ],
      ),
    );
  }
}

/// Farsi labels for sync rejection codes. The backend code is the input;
/// the output is always Farsi, never the raw English sentence.
String syncRejectLabel(AppLocalizations l10n, String? code) {
  return switch (code) {
    'invalid_metric' => l10n.syncRejectInvalidMetric,
    'invalid_value' => l10n.syncRejectInvalidValue,
    'unknown_source' => l10n.syncRejectUnknownSource,
    'duplicate' => l10n.syncRejectDuplicate,
    'out_of_order' => l10n.syncRejectOutOfOrder,
    'storage_error' => l10n.syncRejectStorageError,
    _ => l10n.syncRejectUnknown,
  };
}

class _CompletedLine extends StatelessWidget {
  const _CompletedLine({required this.summary});

  final SyncRunSummary summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(
          Icons.check_circle_outline,
          size: 18,
          color: context.tokens.success,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            context.l10n.syncSyncCompleted,
            style: AppTypeScale.small.copyWith(color: context.tokens.success),
          ),
        ),
      ],
    );
  }
}

class _NoteLine extends StatelessWidget {
  const _NoteLine({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 18, color: context.tokens.textSubtle),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: Text(text, style: AppTypeScale.small)),
      ],
    );
  }
}
