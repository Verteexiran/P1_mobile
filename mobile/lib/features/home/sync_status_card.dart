/// Sync card shown on Home directly under the gauges section.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/sync/sync_controller.dart';
import 'package:test_p1/core/features/sync/sync_providers.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/design_system/components/app_list.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The sync status card, shown on the home screen.
class SyncStatusCard extends ConsumerWidget {
  const SyncStatusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final SyncState state = ref.watch(syncControllerProvider);
    final AppLocalizations l10n = context.l10n;
    final AppThemeTokens tokens = context.tokens;

    String statusWord() {
      if (state.isRunning) return l10n.syncSyncing;
      if (state.errorCode != null) return l10n.syncSyncError;
      if (!state.signedIn) return l10n.syncSignedOut;
      if (state.offline) return l10n.syncOffline;
      return l10n.syncDeviceConnected;
    }

    Color dotColor() {
      if (state.isRunning) return tokens.warning;
      if (state.errorCode != null) return tokens.warning;
      if (!state.signedIn) return tokens.textSubtle;
      if (state.offline) return tokens.warning;
      return tokens.primary;
    }

    String lastSyncLine() {
      if (state.lastSyncAt == null) {
        return '${l10n.syncLastUpload}: ${l10n.syncNeverSynced}';
      } else {
        return '${l10n.syncLastUpload}: ${JalaliDates.dateTime(state.lastSyncAt!.toUtc())}';
      }
    }

    return AppListRow(
      onTap: state.isRunning ? null : () => ref.read(syncControllerProvider.notifier).run(trigger: SyncRunTrigger.manual),
      leading: Icon(Icons.sync, size: 24, color: tokens.textMuted),
      title: l10n.syncCardTitle,
      subtitleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              StatusDot(color: dotColor()),
              const SizedBox(width: AppSpacing.xs),
              Text(
                statusWord(),
                style: AppTypeScale.caption.copyWith(color: tokens.textSubtle),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(lastSyncLine(), style: AppTypeScale.caption.copyWith(color: tokens.textSubtle)),
        ],
      ),
      trailing: Text(
        l10n.syncNow,
        style: AppTypeScale.smallMedium.copyWith(color: tokens.primary),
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
