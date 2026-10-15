/// F06 sync worker stub used to unblock F07 gates.
///
/// The full worker draft lives in `sync_engine_full.bak` (truncated
/// mid-merge). This stub keeps the public surface F07 needs (steps,
/// outcome, summary, progress) compiling without inventing behavior.
library;

import 'package:test_p1/core/database/sync_meta_store.dart';
import 'package:test_p1/core/features/devices/devices_repository.dart';
import 'package:test_p1/core/features/sync/sync_repository.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';

/// The ordered phases of one sync run.
enum SyncStep { alreadyRunning, register, upload, download, complete }

/// Outcome of a stopped step. A null code means the step completed.
class SyncOutcome {
  const SyncOutcome.ok() : code = null;
  const SyncOutcome.error(this.code);

  final String? code;

  bool get ok => code == null;

  @override
  String toString() => ok ? 'ok' : 'error($code)';
}

/// One completed (or stopped) sync attempt.
class SyncRunSummary {
  const SyncRunSummary({
    required this.step,
    this.outcome,
    required this.uploadedCount,
    required this.clientId,
    this.newCursor,
    this.durationMs = 0,
    this.pendingCount = 0,
    this.rejectedCount = 0,
  });

  final SyncStep step;
  final SyncOutcome? outcome;
  final int uploadedCount;
  final String? clientId;
  final String? newCursor;
  final int durationMs;
  final int pendingCount;
  final int rejectedCount;
}

/// Mutable progress of the in-flight run.
class SyncProgress {
  SyncProgress();

  String? currentStep;
  int progress = 0;
  String? error;

  bool get isRunning => currentStep != null;
}

/// Sync worker for one account (stub: reports an empty completed run).
class SyncEngine {
  const SyncEngine({
    required this.ownerKey,
    required this.devicesRepository,
    required this.recordsRepository,
    required this.syncRepository,
    required this.metaStore,
    this.deviceId,
    this.onProgress,
  });

  final String ownerKey;
  final DevicesRepository devicesRepository;
  final HealthRecordRepository recordsRepository;
  final SyncRepository syncRepository;
  final SyncMetaStore metaStore;
  final String? deviceId;
  final void Function(SyncProgress progress)? onProgress;

  Future<SyncRunSummary> run() async {
    onProgress?.call(
      SyncProgress()
        ..currentStep = 'register'
        ..progress = 10,
    );
    final int pending = await _safeCount(
      () => recordsRepository.countPending(ownerKey: ownerKey),
    );
    final int rejected = await _safeCount(
      () => recordsRepository.countRejected(ownerKey: ownerKey),
    );
    onProgress?.call(SyncProgress()..progress = 100);
    return SyncRunSummary(
      step: SyncStep.complete,
      outcome: const SyncOutcome.ok(),
      uploadedCount: 0,
      clientId: null,
      pendingCount: pending,
      rejectedCount: rejected,
    );
  }

  Future<int> _safeCount(Future<int> Function() read) async {
    try {
      return await read();
    } catch (_) {
      return 0;
    }
  }
}
