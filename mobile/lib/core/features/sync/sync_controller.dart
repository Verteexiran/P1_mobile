/// State container for the sync card. Never throws; errors become
/// `errorCode` and the UI renders the Farsi message.
library;

import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/database/sync_meta_store.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/devices/devices_repository.dart';
import 'package:test_p1/core/features/sync/sync_engine.dart';
import 'package:test_p1/core/features/sync/sync_providers.dart';
import 'package:test_p1/core/features/sync/sync_repository.dart';
import 'package:test_p1/features/auth/session_controller.dart';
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
    this.signedIn = true,
    this.offline = false,
  });

  final bool isRunning;
  final int progress;
  final String? step;
  final String? errorCode;
  final SyncRunSummary? summary;
  final DateTime? lastSyncAt;
  final int pendingCount;
  final int rejectedCount;
  final bool signedIn;
  final bool offline;

  SyncState copyWith({
    bool? isRunning,
    int? progress,
    String? Function()? step,
    String? Function()? errorCode,
    SyncRunSummary? Function()? summary,
    DateTime? Function()? lastSyncAt,
    int? pendingCount,
    int? rejectedCount,
    bool? signedIn,
    bool? offline,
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
      signedIn: signedIn ?? this.signedIn,
      offline: offline ?? this.offline,
    );
  }
}

/// Triggers that start a sync run.
enum SyncRunTrigger { none, open, signIn, foreground, manualEntry, manual }

/// Sync state controller. Never throws: errors are stored as `errorCode` and
/// surfaced to the card.
class SyncController extends Notifier<SyncState> {
  SyncController();

  DateTime? _lastAuto;

  /// Automatic sync (app start, sign-in, foreground resume, post-save) is
  /// inert under `flutter test`: the platform channels the sync pipeline
  /// touches (keychain, database) never reply under the test binding, so
  /// the pipeline's safety timeouts would leave pending timers behind and
  /// fail the binding's invariants. Widget tests therefore never auto-start
  /// a run; dedicated tests drive [run] manually with in-memory stores.
  /// Set to `false` (and restore it afterwards) to exercise auto triggers.
  static bool debugSuppressAutoSync =
      !kReleaseMode && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  SyncState build() {
    // The card shows pending/rejected counts before any run happens; load
    // them right away (advisory - failures keep the zeroed state).
    if (!debugSuppressAutoSync) {
      Future<void>.microtask(refreshCounts);
    }
    return const SyncState();
  }

  Future<void> refreshCounts() async {
    try {
      final String owner = await _ownerKey();
      final HealthRecordRepository? repo = await _recordsRepository();
      if (repo == null) {
        return;
      }
      final int pending = await repo
          .countPending(ownerKey: owner)
          .timeout(const Duration(seconds: 3));
      final int rejected = await repo
          .countRejected(ownerKey: owner)
          .timeout(const Duration(seconds: 3));
      DateTime? last = state.lastSyncAt;
      try {
        final SyncMetaStore meta = await ref
            .read(syncMetaStoreProvider)
            .timeout(const Duration(seconds: 3));
        final int? ms = await meta
            .readLastSyncAt(owner)
            .timeout(const Duration(seconds: 2));
        if (ms != null) {
          last = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
        }
      } catch (_) {
        // Keep the previous timestamp.
      }
      state = state.copyWith(
        pendingCount: pending,
        rejectedCount: rejected,
        lastSyncAt: () => last,
      );
    } catch (_) {
      // Counts are advisory; the card keeps its previous state.
    }
  }

  Future<void> requestAuto({required SyncRunTrigger trigger}) async {
    if (debugSuppressAutoSync) {
      return;
    }
    final DateTime now = DateTime.now().toUtc();
    if (_lastAuto != null &&
        now.difference(_lastAuto!).inSeconds < 10 &&
        trigger == SyncRunTrigger.manualEntry) {
      return;
    }
    _lastAuto = now;
    await run(trigger: trigger);
  }

  Future<void> run({required SyncRunTrigger trigger}) async {
    if (state.isRunning) {
      return;
    }
    final bool signedIn = _isSignedIn();
    if (!signedIn) {
      state = state.copyWith(signedIn: false, offline: false);
      await refreshCounts();
      state = state.copyWith(signedIn: false);
      return;
    }
    state = state.copyWith(
      isRunning: true,
      progress: 5,
      step: () => 'register',
      errorCode: () => null,
      signedIn: true,
      offline: false,
    );
    try {
      final String owner = await _ownerKey();
      final DevicesRepository devices = ref.read(devicesRepositoryProvider);
      final HealthRecordRepository? records = await _recordsRepository();
      SyncMetaStore? meta;
      try {
        meta = await ref
            .read(syncMetaStoreProvider)
            .timeout(const Duration(seconds: 3));
      } catch (_) {
        meta = null;
      }
      final SyncRepository sync = ref.read(syncRepositoryProvider);
      if (records == null || meta == null) {
        state = state.copyWith(
          isRunning: false,
          progress: 0,
          errorCode: () => 'unknown',
        );
        return;
      }
      final SyncEngine engine = SyncEngine(
        ownerKey: owner,
        devicesRepository: devices,
        recordsRepository: records,
        syncRepository: sync,
        metaStore: meta,
        onProgress: (SyncProgress progress) {
          state = state.copyWith(
            isRunning: true,
            progress: progress.progress,
            step: () => progress.currentStep,
            errorCode: () => null,
          );
        },
      );
      // Watchdog: a stalled platform plugin (keychain, database) must never
      // leave the card spinning forever; the timeout surfaces as 'unknown'.
      final SyncRunSummary summary = await engine.run().timeout(
        const Duration(minutes: 2),
      );
      final String? code = summary.outcome?.code;
      final bool offline =
          code == AppErrorCode.network ||
          code == AppErrorCode.timeout ||
          code == AppErrorCode.offline;
      DateTime? last = state.lastSyncAt;
      if (summary.step == SyncStep.complete) {
        try {
          final int? ms = await meta
              .readLastSyncAt(owner)
              .timeout(const Duration(seconds: 2));
          if (ms != null) {
            last = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
          } else {
            last = DateTime.now().toUtc();
          }
        } catch (_) {
          last = DateTime.now().toUtc();
        }
      }
      state = state.copyWith(
        isRunning: false,
        progress: summary.step == SyncStep.complete ? 100 : state.progress,
        step: () => null,
        errorCode: () => code,
        summary: () => summary,
        lastSyncAt: () => last,
        pendingCount: summary.pendingCount,
        rejectedCount: summary.rejectedCount,
        offline: offline,
      );
    } on AppFailure catch (failure) {
      final bool offline =
          failure.resolvedCode == AppErrorCode.network ||
          failure.resolvedCode == AppErrorCode.timeout ||
          failure.resolvedCode == AppErrorCode.offline;
      state = state.copyWith(
        isRunning: false,
        progress: 0,
        errorCode: () => failure.resolvedCode,
        offline: offline,
      );
    } catch (_) {
      state = state.copyWith(
        isRunning: false,
        progress: 0,
        errorCode: () => 'unknown',
      );
    }
  }

  bool _isSignedIn() {
    try {
      return ref.read(sessionControllerProvider) == SessionStatus.signedIn;
    } catch (_) {
      return true;
    }
  }

  Future<String> _ownerKey() async {
    try {
      final RecordsOwnerStore store = ref.read(recordsOwnerStoreProvider);
      final String? stored = await store.readOwner().timeout(
        const Duration(seconds: 2),
        onTimeout: () => null,
      );
      if (stored != null && stored.isNotEmpty) {
        return stored;
      }
    } catch (_) {
      // Fall through to the local fallback.
    }
    return 'local';
  }

  Future<HealthRecordRepository?> _recordsRepository() async {
    try {
      return await ref
          .read(healthRecordRepositoryProvider)
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      return null;
    }
  }
}
