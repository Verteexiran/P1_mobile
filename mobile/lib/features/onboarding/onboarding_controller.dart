import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/records/data/records_owner.dart';
import 'package:test_p1/features/records/data/health_record_repository.dart';
import 'package:test_p1/features/records/data/records_providers.dart';
import 'package:test_p1/features/onboarding/onboarding_store.dart';
import 'package:test_p1/features/profile/profile_repository.dart';
import 'package:test_p1/features/profile/profile_validators.dart';

/// The first-login onboarding flow. Asks about the contract fields only:
/// name, age, gender, height (+unit) and weight (+unit) - nothing else
/// (docs/api/profile.md).
///
/// Every step is optional: skipping leaves the answer absent from the
/// final PATCH, and finishing with nothing answered sends no request at
/// all (the contract's PATCH rejects an empty body). The flow ends with
/// one partial `PATCH /profile` carrying exactly what was answered.
class OnboardingController extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  /// name, age, gender, height, weight.
  static const int stepCount = 5;

  /// Steps whose answer carries a unit: 3 = height, 4 = weight.
  static const List<int> unitSteps = <int>[3, 4];

  @visibleForTesting
  int get step => state.step;

  @visibleForTesting
  Map<int, String?> get answers => Map.unmodifiable(state.answers);

  @visibleForTesting
  Map<int, String?> get units => Map.unmodifiable(state.units);

  bool get isComplete => state.status == OnboardingStatus.completed;

  /// Records the unit picked on a measurement step (`cm|m|in`, `kg|lb`).
  /// The unit has to be stored before the value is validated because the
  /// contract's ranges are per unit.
  void setUnit(int step, String unit) {
    if (!unitSteps.contains(step)) return;
    final Map<int, String?> updated = Map.of(state.units);
    updated[step] = unit;
    state = state.copyWith(
      units: updated,
      failure: () => null,
      error: () => null,
    );
  }

  /// Validates and records the answer of the current step. On a broken
  /// rule the answer is dropped, the [ProfileValidationError] lands on
  /// [OnboardingState.error] and this returns false.
  bool answerCurrent(String answer) {
    final ProfileValidationError? error = _validate(answer);
    if (error != null) {
      state = state.copyWith(error: () => error, failure: () => null);
      return false;
    }
    // Numeric answers are stored in Latin digits so the PATCH body stays
    // ASCII whatever keyboard produced them (rules 1/4).
    final String stored = switch (state.step) {
      1 || 3 || 4 => PersianNumbers.toLatin(answer),
      _ => answer,
    };
    final Map<int, String?> updated = Map.of(state.answers);
    updated[state.step] = stored.isEmpty ? null : stored;
    state = state.copyWith(
      answers: updated,
      failure: () => null,
      error: () => null,
    );
    return true;
  }

  /// Records the answer, then steps forward - or, on the last step, ends
  /// the flow with the partial PATCH. Returns whether the flow moved on.
  Future<bool> submitCurrent(String answer) async {
    if (!answerCurrent(answer)) return false;
    if (state.step >= stepCount - 1) return _finishPatch();
    state = state.copyWith(step: state.step + 1);
    return true;
  }

  void next() {
    if (state.step >= stepCount - 1) return;
    _goTo(state.step + 1);
  }

  /// Every step is optional: skipping records nothing and moves on.
  void skip() {
    if (state.step >= stepCount - 1) return;
    _goTo(state.step + 1);
  }

  void back() {
    if (state.step <= 0) return;
    _goTo(state.step - 1);
  }

  ProfileValidationError? validateCurrent(String answer) => _validate(answer);

  /// Ends the flow with whatever was answered so far. An empty patch
  /// never reaches the network - the local flag is just written.
  Future<bool> finish() async {
    if (state.status == OnboardingStatus.completed) return true;
    return _finishPatch();
  }

  void _goTo(int step) {
    state = state.copyWith(step: step, failure: () => null, error: () => null);
  }

  /// Only answered steps travel; skipped steps stay absent, and height /
  /// weight always go as value+unit pairs (contract rule).
  Map<String, Object?> _buildPatch() {
    final Map<String, Object?> patch = <String, Object?>{};
    for (int i = 0; i < stepCount; i++) {
      final String? value = state.answers[i];
      if (value == null || value.isEmpty) continue;
      if (i == 0) {
        patch['name'] = value;
      } else if (i == 1) {
        final int? age = int.tryParse(value);
        if (age != null) patch['age'] = age;
      } else if (i == 2) {
        patch['gender'] = value;
      } else if (i == 3) {
        final double? height = double.tryParse(value);
        if (height != null) {
          patch['height'] = height;
          patch['height_unit'] = state.units[3] ?? 'cm';
        }
      } else if (i == 4) {
        final double? weight = double.tryParse(value);
        if (weight != null) {
          patch['weight'] = weight;
          patch['weight_unit'] = state.units[4] ?? 'kg';
        }
      }
    }
    return patch;
  }

  /// Client-side validation for the current step, straight from the
  /// contract's rules. An empty answer is valid: it means "leave unset".
  ProfileValidationError? _validate(String answer) {
    if (answer.isEmpty) return null;
    switch (state.step) {
      case 0:
        return ProfileValidators.name(answer);
      case 1:
        return ProfileValidators.age(answer);
      case 2:
        return ProfileValidators.genders.contains(answer)
            ? null
            : ProfileValidationError.genderInvalid;
      case 3:
        return ProfileValidators.height(answer, unit: state.units[3] ?? 'cm');
      case 4:
        return ProfileValidators.weight(answer, unit: state.units[4] ?? 'kg');
      default:
        return null;
    }
  }

  /// Sends the partial PATCH and then marks the flow done locally. The
  /// local flag is written only after the server accepted (or had
  /// nothing to accept), so a failure leaves the flow resumable.
  Future<bool> _finishPatch() async {
    final Map<String, Object?> patch = _buildPatch();
    state = state.copyWith(status: OnboardingStatus.saving);
    if (patch.isEmpty) {
      await _markCompleted();
      state = const OnboardingState(status: OnboardingStatus.completed);
      return true;
    }
    final ApiResult<ProfileDto> result = await ref
        .read(profileRepositoryProvider)
        .updateProfile(patch);
    switch (result) {
      case ApiOk<ProfileDto>():
        await _createWeightRecordIfNeeded();
        try {
          ref.invalidate(dashboardControllerProvider);
        } catch (_) {}
        await _markCompleted();
        state = const OnboardingState(status: OnboardingStatus.completed);
        return true;
      case ApiErr<ProfileDto>(:final AppFailure failure):
        state = state.copyWith(
          status: OnboardingStatus.collecting,
          failure: () => failure,
        );
        return false;
    }
  }

  /// Mirrors ProfileController: a weight captured during onboarding also
  /// becomes the first weight record so Home's latest-weight card is not
  /// empty on day one.
  Future<void> _createWeightRecordIfNeeded() async {
    final String? raw = state.answers[4];
    if (raw == null || raw.trim().isEmpty) return;
    final double? value = double.tryParse(raw);
    if (value == null) return;
    try {
      final HealthRecordRepository repo = await ref.read(
        healthRecordRepositoryProvider,
      );
      final RecordsOwnerStore ownerStore = ref.read(recordsOwnerStoreProvider);
      String ownerKey = 'local';
      try {
        ownerKey = await ownerStore.readOwner() ?? ownerKey;
      } catch (_) {
        // ignore
      }
      await repo.create(
        ownerKey: ownerKey,
        clientRecordId: 'onboarding-${DateTime.now().millisecondsSinceEpoch}',
        metricType: 'weight',
        valueNum: value,
        unit: state.units[4] ?? 'kg',
        measuredAtUtc: DateTime.now(),
      );
    } catch (_) {
      // Local storage may be unavailable in tests; never block completion.
    }
  }

  /// Writes the local "done" flag. The flag is an optimization: a
  /// failed write must never block a flow the server already accepted.
  Future<void> _markCompleted() async {
    try {
      await ref.read(onboardingStoreProvider).setCompleted();
    } catch (_) {
      // Storage unavailable: the next launch simply asks again.
    }
  }
}

/// Where the flow stands: the current step, the answers so far, and the
/// API failure or validation error of the last action.
class OnboardingState {
  const OnboardingState({
    this.step = 0,
    this.answers = const <int, String?>{},
    this.units = const <int, String?>{3: 'cm', 4: 'kg'},
    this.status = OnboardingStatus.collecting,
    this.failure,
    this.error,
  });

  final int step;

  /// Answer per step; absent or null means the user skipped that step.
  final Map<int, String?> answers;

  /// Chosen unit per measurement step (3: height, 4: weight).
  final Map<int, String?> units;

  final OnboardingStatus status;

  /// Set only when `PATCH /profile` failed.
  final AppFailure? failure;

  /// Set only when an answer broke a contract validation rule.
  final ProfileValidationError? error;

  OnboardingState copyWith({
    int? step,
    Map<int, String?>? answers,
    Map<int, String?>? units,
    OnboardingStatus? status,
    AppFailure? Function()? failure,
    ProfileValidationError? Function()? error,
  }) {
    return OnboardingState(
      step: step ?? this.step,
      answers: answers ?? this.answers,
      units: units ?? this.units,
      status: status ?? this.status,
      failure: failure != null ? failure() : this.failure,
      error: error != null ? error() : this.error,
    );
  }
}

enum OnboardingStatus { collecting, saving, completed }

/// The onboarding flow. Tests override it with a fake repository and an
/// in-memory store.
final NotifierProvider<OnboardingController, OnboardingState>
onboardingProvider = NotifierProvider<OnboardingController, OnboardingState>(
  OnboardingController.new,
);
