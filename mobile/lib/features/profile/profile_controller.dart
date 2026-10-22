import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/features/profile/profile_repository.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_providers.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/records/data/records_owner.dart';

/// Where the Profile tab stands.
enum ProfileStatus { initial, loading, loaded, saving }

/// State of the Profile tab: the loaded profile plus the save status.
class ProfileState {
  const ProfileState({
    this.status = ProfileStatus.initial,
    this.profile,
    this.failure,
  });

  final ProfileStatus status;
  final ProfileDto? profile;
  final AppFailure? failure;

  ProfileState copyWith({
    ProfileStatus? status,
    ProfileDto? Function()? profile,
    AppFailure? Function()? failure,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: profile != null ? profile() : this.profile,
      failure: failure != null ? failure() : this.failure,
    );
  }
}

/// Loads `GET /profile` and saves edits through `PATCH /profile`.
///
/// [save] takes the edited values (null = cleared) and builds the **diff**
/// against the loaded profile: only changed keys travel, height/weight
/// travel as value+unit pairs, clearing sends both halves as explicit
/// nulls, and no change means no request at all. The body never carries
/// `user_id`.
class ProfileController extends Notifier<ProfileState> {
  @override
  ProfileState build() => const ProfileState();

  Future<void> load() async {
    if (state.status == ProfileStatus.loading) return;
    state = state.copyWith(status: ProfileStatus.loading, failure: () => null);
    final ApiResult<ProfileDto> result = await ref
        .read(profileRepositoryProvider)
        .getProfile();
    switch (result) {
      case ApiOk<ProfileDto>(:final ProfileDto data):
        state = state.copyWith(
          status: ProfileStatus.loaded,
          profile: () => data,
          failure: () => null,
        );
      case ApiErr<ProfileDto>(:final AppFailure failure):
        state = state.copyWith(
          status: ProfileStatus.loaded,
          failure: () => failure,
        );
    }
  }

  /// Saves the edited values; returns true when the profile is fresh.
  Future<bool> save({
    required String? name,
    required int? age,
    required String? gender,
    required double? height,
    required String? heightUnit,
    required double? weight,
    required String? weightUnit,
  }) async {
    final ProfileDto? current = state.profile;
    if (current == null || state.status == ProfileStatus.saving) return false;
    final Map<String, Object?> diff = buildDiff(
      current,
      name: name,
      age: age,
      gender: gender,
      height: height,
      heightUnit: heightUnit,
      weight: weight,
      weightUnit: weightUnit,
    );
    if (diff.isEmpty) return true;
    state = state.copyWith(status: ProfileStatus.saving, failure: () => null);
    final ApiResult<ProfileDto> result = await ref
        .read(profileRepositoryProvider)
        .updateProfile(diff);
    switch (result) {
      case ApiOk<ProfileDto>(:final ProfileDto data):
        state = state.copyWith(
          status: ProfileStatus.loaded,
          profile: () => data,
          failure: () => null,
        );
        // Single source of truth: create a weight health record so Home gauge
        // and Insights reflect this change immediately (they read from the
        // health record stream, not the profile field).
        final bool weightChanged =
            weight != current.weight || weightUnit != current.weightUnit;
        if (weightChanged && weight != null) {
          HealthRecordRepository? recordsRepo;
          try {
            recordsRepo = await ref.read(healthRecordRepositoryProvider);
          } catch (_) {
            recordsRepo = null;
          }
          if (recordsRepo != null) {
            final String ownerKey = await _ownerKey();
            final DateTime measuredAt = DateTime.now().toUtc();
            await recordsRepo.create(
              ownerKey: ownerKey,
              clientRecordId:
                  'profile-save-${DateTime.now().millisecondsSinceEpoch}',
              metricType: 'weight',
              valueNum: weight,
              unit: weightUnit,
              measuredAtUtc: measuredAt,
            );
          }
        }
        // Invalidate dashboard so Home gauge & Insights refresh immediately.
        ref.invalidate(dashboardControllerProvider);
        return true;
      case ApiErr<ProfileDto>(:final AppFailure failure):
        state = state.copyWith(
          status: ProfileStatus.loaded,
          failure: () => failure,
        );
        return false;
    }
  }

  /// Pure diff builder, unit-tested without a container.
  static Map<String, Object?> buildDiff(
    ProfileDto current, {
    required String? name,
    required int? age,
    required String? gender,
    required double? height,
    required String? heightUnit,
    required double? weight,
    required String? weightUnit,
  }) {
    final Map<String, Object?> diff = <String, Object?>{};
    if (name != current.name) diff['name'] = name;
    if (age != current.age) diff['age'] = age;
    if (gender != current.gender) diff['gender'] = gender;
    final bool heightChanged =
        height != current.height || heightUnit != current.heightUnit;
    if (heightChanged) {
      if (height == null) {
        // Clearing: both halves go as explicit nulls (contract rule).
        final bool wasSet =
            current.height != null || current.heightUnit != null;
        if (wasSet) {
          diff['height'] = null;
          diff['height_unit'] = null;
        }
      } else {
        diff['height'] = height;
        diff['height_unit'] = heightUnit;
      }
    }
    final bool weightChanged =
        weight != current.weight || weightUnit != current.weightUnit;
    if (weightChanged) {
      if (weight == null) {
        final bool wasSet =
            current.weight != null || current.weightUnit != null;
        if (wasSet) {
          diff['weight'] = null;
          diff['weight_unit'] = null;
        }
      } else {
        diff['weight'] = weight;
        diff['weight_unit'] = weightUnit;
      }
    }
    return diff;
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
}

/// The Profile tab. Overridden in tests with a fake repository.
final NotifierProvider<ProfileController, ProfileState>
profileControllerProvider = NotifierProvider<ProfileController, ProfileState>(
  ProfileController.new,
);
