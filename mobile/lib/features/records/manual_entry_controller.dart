import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/features/sync/sync_controller.dart';
import 'package:test_p1/core/features/sync/sync_providers.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/profile/profile_controller.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/records_providers.dart';
import 'package:test_p1/features/records/records_catalog.dart';
import 'package:test_p1/features/records/records_list_controller.dart';
import 'package:test_p1/features/records/records_validators.dart';

/// Draft state of the manual entry form.
class ManualEntryState {
  const ManualEntryState({
    this.metricKey = 'heart_rate',
    this.saving = false,
    this.savedId,
    this.valueError,
    this.secondaryError,
    this.formError,
  });

  final String metricKey;
  final bool saving;
  final int? savedId;
  final String? valueError;
  final String? secondaryError;
  final String? formError;

  ManualEntryState copyWith({
    String? metricKey,
    bool? saving,
    int? Function()? savedId,
    String? Function()? valueError,
    String? Function()? secondaryError,
    String? Function()? formError,
  }) {
    return ManualEntryState(
      metricKey: metricKey ?? this.metricKey,
      saving: saving ?? this.saving,
      savedId: savedId != null ? savedId() : this.savedId,
      valueError: valueError != null ? valueError() : this.valueError,
      secondaryError: secondaryError != null
          ? secondaryError()
          : this.secondaryError,
      formError: formError != null ? formError() : this.formError,
    );
  }
}

/// Saves one hand-entered record locally (fully offline, always pending).
/// Widgets never touch the database directly (rules layering).
class ManualEntryController extends Notifier<ManualEntryState> {
  @override
  ManualEntryState build() => const ManualEntryState();

  void selectMetric(String key) {
    state = state.copyWith(
      metricKey: key,
      valueError: () => null,
      secondaryError: () => null,
      formError: () => null,
    );
  }

  /// Validates (technical only) and inserts. Returns true on success.
  Future<bool> save({
    required String valueRaw,
    required String secondaryRaw,
    required String unitRaw,
    required String noteRaw,
    required DateTime measuredAt,
  }) async {
    final ManualMetric metric = ManualMetrics.byKey(state.metricKey);
    final unitErr = RecordsValidators.unit(unitRaw);
    final noteErr = RecordsValidators.note(noteRaw);
    if (unitErr != null || noteErr != null) {
      state = state.copyWith(formError: () => unitErr ?? noteErr);
      return false;
    }
    final needSecondary = metric.needsSecondary;
    final primary = RecordsValidators.number(
      valueRaw,
      required: !needSecondary && noteRaw.trim().isEmpty,
    );
    String? primaryErr = primary.error;
    if (primary.value != null) {
      if (state.metricKey == 'steps') {
        final double v = primary.value!;
        if (v < 0 || v > 100000 || v != v.roundToDouble()) {
          primaryErr = 'invalidNumber';
        }
      } else if (state.metricKey == 'sleep') {
        final double v = primary.value!;
        if (v < 0 || v > 1440) primaryErr = 'invalidNumber';
      }
    }
    final secondary = needSecondary
        ? RecordsValidators.number(secondaryRaw, required: true)
        : (value: null, error: null);
    state = state.copyWith(
      valueError: () => primaryErr,
      secondaryError: () => secondary.error,
      formError: () => null,
    );
    if (primaryErr != null || secondary.error != null) return false;
    final String? cleanNote = RecordsValidators.cleanText(noteRaw);
    final String? needsValue = RecordsValidators.requireOneValue(
      a: primary.value,
      b: secondary.value,
      text: cleanNote,
    );
    if (needsValue != null) {
      state = state.copyWith(formError: () => needsValue);
      return false;
    }
    state = state.copyWith(saving: true, formError: () => null);
    try {
      final String owner = await _ownerKey();
      final HealthRecordRepository repo = await ref.read(
        healthRecordRepositoryProvider,
      );
      final String clientId = _newClientId();
      final row = await repo.create(
        ownerKey: owner,
        clientRecordId: clientId,
        metricType: metric.key,
        valueNum: primary.value,
        valueNumSecondary: secondary.value,
        valueText: cleanNote,
        unit: unitRaw.trim().isEmpty ? metric.defaultUnit : unitRaw.trim(),
        measuredAtUtc: measuredAt.toUtc(),
      );
      state = state.copyWith(saving: false, savedId: () => row.id);
      // HOTFIX: the dashboard's latest-values cache is built once and kept
      // alive under Home; without this the new record only appears after an
      // app restart. Invalidate lazily so the next watch refetches locally
      // (latest values) and the list rebuilds if already mounted.
      ref.invalidate(dashboardControllerProvider);
      ref.invalidate(recordsListControllerProvider);
      // Debounced background sync: never blocks the save path; the
      // controller skips while signed out or offline with a clear message.
      // Skipped entirely under `flutter test`: the debounce timer would
      // outlive short widget tests (see SyncController.debugSuppressAutoSync).
      if (!SyncController.debugSuppressAutoSync) {
        Future<void>(() async {
          await Future<void>.delayed(const Duration(seconds: 2));
          try {
            await ref
                .read(syncControllerProvider.notifier)
                .requestAuto(trigger: SyncRunTrigger.manualEntry);
          } catch (_) {
            // Auto-sync must never break manual entry.
          }
        });
      }
      return true;
    } catch (_) {
      state = state.copyWith(saving: false, formError: () => 'saveFailed');
      return false;
    }
  }

  Future<String> _ownerKey() async {
    final String? stored = await ref
        .read(recordsOwnerStoreProvider)
        .readOwner();
    if (stored != null && stored.isNotEmpty) return stored;
    // Fall back to the cached profile identity; never sent anywhere.
    final profile = ref.read(profileControllerProvider).profile;
    final String fallback = profile == null
        ? 'local'
        : 'user-${profile.userId}';
    await ref.read(recordsOwnerStoreProvider).setOwner(fallback);
    return fallback;
  }

  String _newClientId() {
    final int now = DateTime.now().toUtc().microsecondsSinceEpoch;
    final int rand = (now ^ 0x9E3779B9) & 0xFFFFFFFF;
    final String tail = rand.toRadixString(16).padLeft(8, '0');
    return '${now.toRadixString(16)}-$tail-4f05-manual-local';
  }
}

final NotifierProvider<ManualEntryController, ManualEntryState>
manualEntryControllerProvider =
    NotifierProvider<ManualEntryController, ManualEntryState>(
      ManualEntryController.new,
    );
