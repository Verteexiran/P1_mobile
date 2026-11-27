import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/features/profile/profile_controller.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';

class RecordsListState {
  const RecordsListState({
    this.items = const <HealthRecordLocal>[],
    this.loading = true,
    this.loadingMore = false,
    this.total = 0,
    this.hasMore = false,
    this.metric,
    this.source,
    this.startUtc,
    this.endUtc,
    this.error,
  });

  final List<HealthRecordLocal> items;
  final bool loading;
  final bool loadingMore;
  final int total;
  final bool hasMore;
  final String? metric;
  final String? source;
  final DateTime? startUtc;
  final DateTime? endUtc;
  final String? error;

  /// Iterable of [HealthRecordLocal] rows for display in the list.
  List<HealthRecordLocal> get rows => items;

  RecordsListState copyWith({
    List<HealthRecordLocal>? items,
    bool? loading,
    bool? loadingMore,
    int? total,
    bool? hasMore,
    String? Function()? metric,
    String? Function()? source,
    DateTime? Function()? startUtc,
    DateTime? Function()? endUtc,
    String? Function()? error,
  }) {
    return RecordsListState(
      items: items ?? this.items,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      total: total ?? this.total,
      hasMore: hasMore ?? this.hasMore,
      metric: metric != null ? metric() : this.metric,
      source: source != null ? source() : this.source,
      startUtc: startUtc != null ? startUtc() : this.startUtc,
      endUtc: endUtc != null ? endUtc() : this.endUtc,
      error: error != null ? error() : this.error,
    );
  }
}

/// Paged local record list (filters + limit/offset). Offline only.
class RecordsListController extends Notifier<RecordsListState> {
  static const int pageSize = 50;

  @override
  RecordsListState build() {
    Future.microtask(refresh);
    return const RecordsListState();
  }

  Future<void> refresh() async {
    state = state.copyWith(loading: true, error: () => null);
    try {
      final page = await _firstPage();
      state = state.copyWith(
        items: page.items
            .where(
              (HealthRecordLocal r) => r.metricType != 'resting_heart_rate',
            )
            .toList(),
        total: page.total,
        hasMore: page.hasMore,
        loading: false,
      );
    } catch (_) {
      state = state.copyWith(loading: false, error: () => 'loadFailed');
    }
  }

  Future<void> loadMore() async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    state = state.copyWith(loadingMore: true);
    try {
      final String owner = await _ownerKey();
      final repo = await ref.read(healthRecordRepositoryProvider);
      final page = await repo.list(
        ownerKey: owner,
        filter: _filter(),
        limit: pageSize,
        offset: state.items.length,
      );
      state = state.copyWith(
        items: [
          ...state.items,
          ...page.items.where(
            (HealthRecordLocal r) => r.metricType != 'resting_heart_rate',
          ),
        ],
        total: page.total,
        hasMore: page.hasMore,
        loadingMore: false,
      );
    } catch (_) {
      state = state.copyWith(loadingMore: false, error: () => 'loadFailed');
    }
  }

  Future<void> applyFilters({
    String? metric,
    String? source,
    DateTime? startUtc,
    DateTime? endUtc,
  }) async {
    state = state.copyWith(
      metric: () => metric,
      source: () => source,
      startUtc: () => startUtc,
      endUtc: () => endUtc,
    );
    await refresh();
  }

  Future<void> clearFilters() async {
    state = state.copyWith(
      metric: () => null,
      source: () => null,
      startUtc: () => null,
      endUtc: () => null,
    );
    await refresh();
  }

  Future<RecordsPage> _firstPage() async {
    final String owner = await _ownerKey();
    final repo = await ref.read(healthRecordRepositoryProvider);
    return repo.list(ownerKey: owner, filter: _filter(), limit: pageSize);
  }

  RecordsFilter _filter() => RecordsFilter(
    metricType: state.metric,
    sourceKey: state.source,
    startUtc: state.startUtc,
    endUtc: state.endUtc,
  );

  Future<String> _ownerKey() async {
    final String? stored = await ref
        .read(recordsOwnerStoreProvider)
        .readOwner();
    if (stored != null && stored.isNotEmpty) return stored;
    final profile = ref.read(profileControllerProvider).profile;
    final String fallback = profile == null
        ? 'local'
        : 'user-${profile.userId}';
    await ref.read(recordsOwnerStoreProvider).setOwner(fallback);
    return fallback;
  }
}

final NotifierProvider<RecordsListController, RecordsListState>
recordsListControllerProvider =
    NotifierProvider<RecordsListController, RecordsListState>(
      RecordsListController.new,
    );
