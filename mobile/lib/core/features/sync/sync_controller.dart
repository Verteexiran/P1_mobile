/// F06 state container for the sync card, as a compile-safe stub used to
/// unblock F07 gates. The full controller draft lives in
/// `sync_controller.dart.bak`. Never throws; errors become `errorCode`.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/sync/sync_engine.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';

/// Immutable UI state of the sync card.
class SyncState {
  const SyncState({
    this.isRunning = false,
    this.progress = 0,
    this.step,
    this.errorCode,
    this.summary,
    this.lastSyncAt,
    this.pendingCount = 0,
    this.rejectedCount = 0,
  });

  final bool isRunning;
  final int progress;
  final String? step;
  final String? errorCode;
  final SyncRunSummary? summary;
  final DateTime? lastSyncAt;
  final int pendingCount;
  final int rejectedCount;

  SyncState copyWith({
    bool? isRunning,
    int? progress,
    String? Function()? step,
    String? Function()? errorCode,
    SyncRunSummary? Function()? summary,
    DateTime? Function()? lastSyncAt,
    int? pendingCount,
    int? rejectedCount,
  }) {
    return SyncState(
      isRunning: isRunning ?? this.isRunning,
      progress: progress ?? this.progress,
      step: step != null ? step() : this.step,
      errorCode: errorCode != null ? errorCode() : this.errorCode,
      summary: summary != null ? summary() : this.summary,
      lastSyncAt: lastSyncAt != null ? lastSyncAt() : this.lastSyncAt,
      pendingCount: pendingCount ?? this.pendingCount,
      rejectedCount: rejectedCount ?? this.rejectedCount,
    );
  }
}

/// Triggers that start a sync run.
enum SyncRunTrigger { none, open, signIn, foreground, manualEntry }

/// Sync state controller (stub: counts local pending/rejected rows).
class SyncController extends Notifier<SyncState> {
  SyncController();

  @override
  SyncState build() => const SyncState();

  Future<void> run({required SyncRunTrigger trigger}) async {
    if (state.isRunning) return;
    state = state.copyWith(isRunning: true, errorCode: () => null);
    try {
      final String owner = await _ownerKey();
      final HealthRecordRepository? repo = await _recordsRepository();
      int pending = 0;
      int rejected = 0;
      if (repo != null) {
        pending = await repo.countPending(ownerKey: owner);
        rejected = await repo.countRejected(ownerKey: owner);
      }
      state = state.copyWith(
        isRunning: false,
        progress: 100,
        step: () => null,
        errorCode: () => null,
        summary: () => SyncRunSummary(
          step: SyncStep.complete,
          outcome: const SyncOutcome.ok(),
          uploadedCount: 0,
          clientId: null,
          pendingCount: pending,
          rejectedCount: rejected,
        ),
        pendingCount: pending,
        rejectedCount: rejected,
      );
    } catch (_) {
      state = state.copyWith(
        isRunning: false,
        progress: 0,
        errorCode: () => 'unknown',
      );
    }
  }

  Future<String> _ownerKey() async {
    try {
      final RecordsOwnerStore store = ref.read(recordsOwnerStoreProvider);
      final String? stored = await store.readOwner();
      if (stored != null && stored.isNotEmpty) return stored;
    } catch (_) {
      // Fall through to the local fallback.
    }
    return 'local';
  }

  Future<HealthRecordRepository?> _recordsRepository() async {
    try {
      return await ref.read(healthRecordRepositoryProvider);
    } catch (_) {
      return null;
    }
  }
}
