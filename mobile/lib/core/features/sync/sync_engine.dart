/// Sync worker for one account: register, bounded upload, cursor download.
///
/// One pass over the account: register (or audit) the device, push bounded
/// per-source batches, pull server changes via cursor pages, then persist
/// bookkeeping. Re-entrant guard: only one run is ever in flight.
library;

import 'package:test_p1/core/database/sync_meta_store.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/devices/devices_repository.dart';
import 'package:test_p1/core/features/sync/sync_repository.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/sync_dtos.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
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

/// Sync worker for one account.
class SyncEngine {
  SyncEngine({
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

  bool _running = false;

  Future<SyncRunSummary> run() async {
    if (_running) {
      return _summary(
        step: SyncStep.alreadyRunning,
        outcome: const SyncOutcome.error('already_running'),
        uploadedCount: 0,
        clientId: null,
      );
    }
    _running = true;
    final DateTime started = DateTime.now().toUtc();
    try {
      _emit('register', 5);
      final int? resolvedDeviceId = await _ensureDevice();
      final SyncStatusResponse status = await _status();
      _emit('upload', 20);
      final SyncUploadOutcome uploaded = await _uploadAll(
        status: status,
        deviceId: resolvedDeviceId,
      );
      if (uploaded.errorCode != null) {
        return await _summary(
          step: SyncStep.upload,
          outcome: SyncOutcome.error(uploaded.errorCode),
          uploadedCount: uploaded.stored,
          clientId: uploaded.clientId,
          started: started,
        );
      }
      _emit('download', 75);
      final String? downloadError = await _downloadAll();
      if (downloadError != null) {
        return await _summary(
          step: SyncStep.download,
          outcome: SyncOutcome.error(downloadError),
          uploadedCount: uploaded.stored,
          clientId: uploaded.clientId,
          started: started,
        );
      }
      await metaStore.writeLastSyncAt(
        ownerKey,
        DateTime.now().toUtc().millisecondsSinceEpoch,
      );
      _emit(null, 100);
      return await _summary(
        step: SyncStep.complete,
        outcome: const SyncOutcome.ok(),
        uploadedCount: uploaded.stored,
        clientId: uploaded.clientId,
        newCursor: uploaded.nextCursor,
        started: started,
      );
    } catch (_) {
      return _summary(
        step: SyncStep.register,
        outcome: const SyncOutcome.error('unknown'),
        uploadedCount: 0,
        clientId: null,
        started: started,
      );
    } finally {
      _running = false;
    }
  }

  void _emit(String? step, int progress) {
    final SyncProgress value = SyncProgress()
      ..currentStep = step
      ..progress = progress;
    onProgress?.call(value);
  }

  Future<int?> _ensureDevice() async {
    final String? storedRaw = await devicesRepository.deviceId;
    final int? stored = int.tryParse(storedRaw ?? '');
    if (stored != null) {
      return stored;
    }
    try {
      final String? registered = await devicesRepository.registerDevice(
        name: 'android',
        sourceKey: 'manual',
      );
      return int.tryParse(registered ?? '');
    } on AppFailure {
      return null;
    }
  }

  Future<SyncStatusResponse> _status() async {
    final ApiResult<SyncStatusResponse> result = await syncRepository
        .getStatus();
    switch (result) {
      case ApiOk<SyncStatusResponse>(:final SyncStatusResponse data):
        return data;
      case ApiErr<SyncStatusResponse>(:final AppFailure failure):
        throw failure;
    }
  }

  Future<SyncUploadOutcome> _uploadAll({
    required SyncStatusResponse status,
    required int? deviceId,
  }) async {
    final int batchSize = status.maxBatchSize <= 0
        ? 500
        : status.maxBatchSize.clamp(1, 500);
    int stored = 0;
    String? lastClientId;
    String? lastCursor;
    final Set<String> skip = <String>{};
    while (true) {
      final List<HealthRecordLocal> batch = await recordsRepository
          .pendingBatch(ownerKey: ownerKey, excludeIds: skip, limit: batchSize);
      if (batch.isEmpty) {
        break;
      }
      final Map<String, List<HealthRecordLocal>> bySource =
          <String, List<HealthRecordLocal>>{};
      for (final HealthRecordLocal record in batch) {
        final String key = record.sourceKey.isEmpty
            ? 'manual'
            : record.sourceKey;
        bySource.putIfAbsent(key, () => <HealthRecordLocal>[]).add(record);
      }
      for (final MapEntry<String, List<HealthRecordLocal>> entry
          in bySource.entries) {
        final String clientId = _batchId();
        final SyncUploadRequest request = SyncUploadRequest(
          sourceKey: entry.key,
          clientId: clientId,
          deviceId: deviceId,
          sentAt: DateTime.now().toUtc(),
          records: entry.value.map(_toUploadRecord).toList(),
        );
        final ApiResult<SyncUploadResponse> result = await syncRepository
            .upload(request);
        switch (result) {
          case ApiOk<SyncUploadResponse>(:final SyncUploadResponse data):
            lastClientId = clientId;
            if (data.nextCursor != null && data.nextCursor!.isNotEmpty) {
              lastCursor = data.nextCursor;
            }
            final Set<String> synced = <String>{
              for (final HealthRecordLocal r in entry.value) r.clientRecordId,
            };
            final Map<String, String> rejectedById = <String, String>{};
            for (final SyncUploadRejection rej in data.rejected) {
              rejectedById[rej.clientRecordId] = rej.code.isEmpty
                  ? 'unknown'
                  : rej.code;
              synced.remove(rej.clientRecordId);
            }
            for (final SyncUploadFailure fail in data.failed) {
              synced.remove(fail.clientRecordId);
              skip.add(fail.clientRecordId);
            }
            if (synced.isNotEmpty) {
              await recordsRepository.markSynced(
                ownerKey: ownerKey,
                clientRecordIds: synced,
              );
              stored += synced.length;
            }
            if (rejectedById.isNotEmpty) {
              await recordsRepository.markRejected(
                ownerKey: ownerKey,
                reasonsByClientId: rejectedById,
              );
            }
          case ApiErr<SyncUploadResponse>(:final AppFailure failure):
            if (_isOffline(failure)) {
              return SyncUploadOutcome(
                stored: stored,
                clientId: lastClientId,
                nextCursor: lastCursor,
                errorCode: failure.resolvedCode,
              );
            }
            if (failure.resolvedCode == AppErrorCode.validationError) {
              for (final HealthRecordLocal r in entry.value) {
                skip.add(r.clientRecordId);
              }
              await recordsRepository.markRejected(
                ownerKey: ownerKey,
                reasonsByClientId: <String, String>{
                  for (final HealthRecordLocal r in entry.value)
                    r.clientRecordId: 'invalid_value',
                },
              );
              continue;
            }
            return SyncUploadOutcome(
              stored: stored,
              clientId: lastClientId,
              nextCursor: lastCursor,
              errorCode: failure.resolvedCode,
            );
        }
      }
      if (batch.length < batchSize) {
        break;
      }
    }
    return SyncUploadOutcome(
      stored: stored,
      clientId: lastClientId,
      nextCursor: lastCursor,
    );
  }

  Future<String?> _downloadAll() async {
    final Set<String> seen = <String>{};
    try {
      final RecordsPage page = await recordsRepository.list(
        ownerKey: ownerKey,
        limit: 50,
      );
      for (final HealthRecordLocal r in page.items) {
        seen.add(r.sourceKey.isEmpty ? 'manual' : r.sourceKey);
      }
    } catch (_) {
      return null;
    }
    final List<String> sources = seen.isEmpty
        ? <String>['manual']
        : seen.toList();
    for (final String sourceKey in sources) {
      String? cursor;
      try {
        cursor = await metaStore.readDownloadCursor(ownerKey, sourceKey);
      } catch (_) {
        cursor = null;
      }
      bool more = true;
      int guard = 0;
      while (more && guard < 25) {
        guard += 1;
        final ApiResult<SyncChangesResponse> result = await syncRepository
            .changes(since: cursor, limit: 200);
        switch (result) {
          case ApiOk<SyncChangesResponse>(:final SyncChangesResponse data):
            for (final SyncChange change in data.changes) {
              if (!change.isUpsert || change.record.isEmpty) {
                continue;
              }
              try {
                await recordsRepository.applyServerRecord(
                  ownerKey: ownerKey,
                  serverId: change.recordId,
                  metricType: _asString(
                    change.record['metric_type'],
                    'heart_rate',
                  ),
                  measuredAtUtc:
                      _asDateTime(change.record['measured_at']) ??
                      change.changedAt.toUtc(),
                  // The frozen A3 shape carries `source_id`, not the stable
                  // string key; a fresh database can re-seed those ids. Use
                  // `source_key` when a newer contract adds it, otherwise
                  // the documented fallback is `manual`.
                  sourceKey:
                      change.record['source_key'] is String &&
                          (change.record['source_key'] as String).isNotEmpty
                      ? change.record['source_key'] as String
                      : 'manual',
                  valueNum: _asDouble(change.record['value_num']),
                  valueNumSecondary: _asDouble(
                    change.record['value_num_secondary'],
                  ),
                  valueText: change.record['value_text'] as String?,
                  unit: change.record['unit'] as String?,
                  sourceRecordId: change.record['source_record_id'] as String?,
                  clientRecordId: change.record['client_record_id'] as String?,
                  remoteCreatedAtUtc:
                      _asDateTime(change.record['created_at']) ??
                      change.changedAt.toUtc(),
                  remoteUpdatedAtUtc:
                      _asDateTime(change.record['updated_at']) ??
                      change.changedAt.toUtc(),
                );
              } catch (_) {
                continue;
              }
            }
            final String? next = data.nextCursor;
            if (next != null && next.isNotEmpty) {
              cursor = next;
              try {
                await metaStore.writeDownloadCursor(ownerKey, sourceKey, next);
              } catch (_) {
                // Bookkeeping must never fail a run.
              }
            }
            more = data.hasMore && next != null && next.isNotEmpty;
            if (!more) {
              break;
            }
          case ApiErr<SyncChangesResponse>(:final AppFailure failure):
            if (_isOffline(failure)) {
              return failure.resolvedCode;
            }
            if (failure.resolvedCode == AppErrorCode.validationError) {
              more = false;
              continue;
            }
            return failure.resolvedCode;
        }
      }
    }
    return null;
  }

  Future<SyncRunSummary> _summary({
    required SyncStep step,
    required SyncOutcome outcome,
    required int uploadedCount,
    required String? clientId,
    String? newCursor,
    DateTime? started,
  }) async {
    int pending = 0;
    int rejected = 0;
    try {
      pending = await recordsRepository.countPending(ownerKey: ownerKey);
    } catch (_) {
      pending = 0;
    }
    try {
      rejected = await recordsRepository.countRejected(ownerKey: ownerKey);
    } catch (_) {
      rejected = 0;
    }
    final int duration = started == null
        ? 0
        : DateTime.now().toUtc().difference(started).inMilliseconds;
    return SyncRunSummary(
      step: step,
      outcome: outcome,
      uploadedCount: uploadedCount,
      clientId: clientId,
      newCursor: newCursor,
      durationMs: duration,
      pendingCount: pending,
      rejectedCount: rejected,
    );
  }

  static bool _isOffline(AppFailure failure) {
    return switch (failure.resolvedCode) {
      AppErrorCode.network ||
      AppErrorCode.timeout ||
      AppErrorCode.offline => true,
      _ => false,
    };
  }

  static String _batchId() {
    final int now = DateTime.now().toUtc().microsecondsSinceEpoch;
    final int rand = (now ^ 0x9E3779B9) & 0xFFFFFFFF;
    final String tail = rand.toRadixString(16).padLeft(8, '0');
    final String raw = '${now.toRadixString(16)}-$tail-sync';
    return raw.length <= 64 ? raw : raw.substring(0, 64);
  }

  static SyncUploadRecord _toUploadRecord(HealthRecordLocal record) {
    Map<String, Object?>? extra;
    final String? raw = record.extra;
    if (raw != null && raw.isNotEmpty) {
      extra = <String, Object?>{'raw': raw};
    }
    return SyncUploadRecord(
      clientRecordId: record.clientRecordId,
      metricType: record.metricType,
      measuredAt: record.measuredAtUtc.toUtc(),
      valueNum: record.valueNum,
      valueNumSecondary: record.valueNumSecondary,
      unit: record.unit,
      valueText: record.valueText,
      sourceRecordId: record.sourceRecordId,
      extra: extra,
    );
  }

  static String _asString(Object? value, String fallback) {
    if (value is String && value.isNotEmpty) {
      return value;
    }
    return fallback;
  }

  static double? _asDouble(Object? value) {
    if (value is double) {
      return value;
    }
    if (value is num && value is! bool) {
      return value.toDouble();
    }
    return null;
  }

  static DateTime? _asDateTime(Object? value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

class SyncUploadOutcome {
  const SyncUploadOutcome({
    required this.stored,
    required this.clientId,
    this.nextCursor,
    this.errorCode,
  });

  final int stored;
  final String? clientId;
  final String? nextCursor;
  final String? errorCode;
}
