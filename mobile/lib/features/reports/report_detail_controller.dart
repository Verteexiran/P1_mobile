/// F09 controller behind the report detail screen (rule 3).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/reports/report_cache.dart';
import 'package:test_p1/core/features/reports/report_dtos.dart';
import 'package:test_p1/core/features/reports/report_status.dart';
import 'package:test_p1/core/features/reports/reports_providers.dart';
import 'package:test_p1/core/features/reports/reports_repository.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/reports/report_detail_state.dart';

/// Loads one full report, handles not-ready/offline, caches finished rows.
class ReportDetailController extends Notifier<ReportDetailState> {
  @override
  ReportDetailState build() => const ReportDetailState();

  /// Loads report [id]: network first, offline cache as fallback.
  Future<void> load(int id) async {
    state = state.copyWith(
      loading: true,
      notReady: false,
      offline: false,
      errorCode: () => null,
    );
    final ReportsRepository repo = ref.read(reportsRepositoryProvider);
    final ApiResult<ReportReadDto> result = await repo.getOne(id);
    switch (result) {
      case ApiOk<ReportReadDto>(:final ReportReadDto data):
        if (data.body == null ||
            data.status == ReportStatus.pending ||
            data.status == ReportStatus.running) {
          state = state.copyWith(
            loading: false,
            report: () => data,
            notReady: true,
          );
          return;
        }
        state = state.copyWith(
          loading: false,
          report: () => data,
          notReady: false,
          fromCache: false,
          errorCode: () => null,
        );
        await _cacheFinished(data);
      case ApiErr<ReportReadDto>(:final AppFailure failure):
        if (_isOffline(failure)) {
          final ReportReadDto? cached = await _readCached(id);
          if (cached != null) {
            state = state.copyWith(
              loading: false,
              report: () => cached,
              fromCache: true,
              offline: true,
            );
            return;
          }
          state = state.copyWith(loading: false, offline: true);
        } else {
          state = state.copyWith(
            loading: false,
            errorCode: () => failure.resolvedCode,
          );
        }
    }
  }

  Future<ReportReadDto?> _readCached(int id) async {
    try {
      final ReportCache cache = await ref.read(reportCacheProvider);
      final CachedReport? hit = await cache.getForOwner(await _owner(), id);
      return hit?.toReadDto();
    } catch (_) {
      return null;
    }
  }

  Future<void> _cacheFinished(ReportReadDto full) async {
    try {
      final ReportCache cache = await ref.read(reportCacheProvider);
      await cache.upsertFinished(ownerKey: await _owner(), report: full);
    } catch (_) {
      // Caching never breaks the detail screen.
    }
  }

  Future<String> _owner() async {
    try {
      final RecordsOwnerStore store = ref.read(recordsOwnerStoreProvider);
      final String? stored = await store.readOwner();
      if (stored != null && stored.isNotEmpty) return stored;
    } catch (_) {
      // Fall through.
    }
    return 'local';
  }

  static bool _isOffline(AppFailure failure) {
    return switch (failure.resolvedCode) {
      AppErrorCode.network ||
      AppErrorCode.timeout ||
      AppErrorCode.offline => true,
      _ => false,
    };
  }
}

/// The single report detail provider.
final NotifierProvider<ReportDetailController, ReportDetailState>
reportDetailControllerProvider =
    NotifierProvider<ReportDetailController, ReportDetailState>(
      ReportDetailController.new,
    );
