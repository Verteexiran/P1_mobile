/// F09 controller behind the reports list tab (rule 3: screens only read
/// providers, never call the repository).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/features/reports/report_cache.dart';
import 'package:test_p1/core/features/reports/report_dtos.dart';
import 'package:test_p1/core/features/reports/reports_providers.dart';
import 'package:test_p1/core/features/reports/reports_repository.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/reports/reports_state.dart';

/// Controller behind the reports list tab.
class ReportsListController extends Notifier<ReportsListState> {
  static const int pageSize = 50;

  @override
  ReportsListState build() => const ReportsListState();

  /// Loads the first page of report metadata.
  Future<void> refresh() async {
    state = state.copyWith(
      loading: true,
      offline: false,
      errorCode: () => null,
    );
    final ReportsRepository repo = ref.read(reportsRepositoryProvider);
    final ApiResult<ReportListDto> result = await repo.list(limit: pageSize);
    switch (result) {
      case ApiOk<ReportListDto>(:final ReportListDto data):
        state = state.copyWith(
          loading: false,
          offline: false,
          items: data.items,
          hasMore: data.hasMore,
          errorCode: () => null,
        );
        await _cacheMetadata(data.items);
      case ApiErr<ReportListDto>(:final AppFailure failure):
        if (_isOffline(failure)) {
          state = state.copyWith(loading: false, offline: true);
        } else {
          state = state.copyWith(
            loading: false,
            offline: false,
            errorCode: () => failure.resolvedCode,
          );
        }
    }
  }

  /// Loads the next page when the server says there is more.
  Future<void> loadMore() async {
    if (!state.hasMore || state.loading) return;
    final ReportsRepository repo = ref.read(reportsRepositoryProvider);
    final ApiResult<ReportListDto> result = await repo.list(
      limit: pageSize,
      offset: state.items.length,
    );
    switch (result) {
      case ApiOk<ReportListDto>(:final ReportListDto data):
        state = state.copyWith(
          items: <ReportMetadataDto>[...state.items, ...data.items],
          hasMore: data.hasMore,
          errorCode: () => null,
        );
        await _cacheMetadata(data.items);
      case ApiErr<ReportListDto>(:final AppFailure failure):
        if (_isOffline(failure)) {
          state = state.copyWith(offline: true);
        } else {
          state = state.copyWith(errorCode: () => failure.resolvedCode);
        }
    }
  }

  /// Requests one report, then fetches it to confirm readiness.
  Future<int?> request({
    required String key,
    String? title,
    String? start,
    String? end,
  }) async {
    state = state.copyWith(
      requesting: true,
      offline: false,
      errorCode: () => null,
    );
    final ReportsRepository repo = ref.read(reportsRepositoryProvider);
    final ApiResult<ReportMetadataDto> posted = await repo.requestReport(
      key: key,
      title: title,
      start: start,
      end: end,
    );
    switch (posted) {
      case ApiErr<ReportMetadataDto>(:final AppFailure failure):
        if (_isOffline(failure)) {
          state = state.copyWith(requesting: false, offline: true);
        } else {
          state = state.copyWith(
            requesting: false,
            errorCode: () => failure.resolvedCode,
          );
        }
        return null;
      case ApiOk<ReportMetadataDto>(:final ReportMetadataDto data):
        final ApiResult<ReportReadDto> fetched = await repo.getOne(data.id);
        if (fetched is ApiOk<ReportReadDto>) {
          await _cacheFinished(fetched.data);
        }
        final List<ReportMetadataDto> items = state.items
            .where((ReportMetadataDto e) => e.id != data.id)
            .toList();
        items.insert(0, data);
        state = state.copyWith(
          requesting: false,
          items: items,
          errorCode: () => null,
        );
        return data.id;
    }
  }

  /// Clears the transient inline error.
  void clearError() {
    state = state.copyWith(errorCode: () => null, offline: false);
  }

  /// Removes a report locally (phone cache + list). Server copy is kept.
  Future<void> deleteReport(int id) async {
    state = state.copyWith(
      items: state.items.where((ReportMetadataDto e) => e.id != id).toList(),
      errorCode: () => null,
    );
    try {
      final ReportCache cache = await ref.read(reportCacheProvider);
      await cache.deleteForOwner(ownerKey: await _ownerKey(), id: id);
    } catch (_) {
      // Caching never breaks the delete flow.
    }
  }

  Future<void> _cacheMetadata(List<ReportMetadataDto> items) async {
    try {
      final ReportCache cache = await ref.read(reportCacheProvider);
      await cache.upsertMetadata(ownerKey: await _ownerKey(), items: items);
    } catch (_) {
      // Caching never breaks the list.
    }
  }

  Future<void> _cacheFinished(ReportReadDto full) async {
    try {
      final ReportCache cache = await ref.read(reportCacheProvider);
      await cache.upsertFinished(ownerKey: await _ownerKey(), report: full);
    } catch (_) {
      // Caching never breaks the request flow.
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

  static bool _isOffline(AppFailure failure) {
    return switch (failure.resolvedCode) {
      AppErrorCode.network ||
      AppErrorCode.timeout ||
      AppErrorCode.offline => true,
      _ => false,
    };
  }
}

/// The single reports list provider.
final NotifierProvider<ReportsListController, ReportsListState>
reportsListControllerProvider =
    NotifierProvider<ReportsListController, ReportsListState>(
      ReportsListController.new,
    );
