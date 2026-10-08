import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/features/profile/profile_repository.dart';

/// A [ProfileDto] with only the fields a test cares about set; the rest
/// stay null exactly like the contract's first (empty) read.
ProfileDto makeProfile({
  int userId = 7,
  String? name,
  int? age,
  String? gender,
  double? height,
  String? heightUnit,
  double? weight,
  String? weightUnit,
  String? email,
  String? phone,
  String createdAt = '2026-01-01T00:00:00Z',
  String updatedAt = '2026-01-02T03:04:05Z',
}) {
  return ProfileDto(
    userId: userId,
    email: email,
    phone: phone,
    name: name,
    age: age,
    gender: gender,
    height: height,
    heightUnit: heightUnit,
    weight: weight,
    weightUnit: weightUnit,
    locale: 'fa-IR',
    timezone: 'Asia/Tehran',
    createdAt: createdAt,
    updatedAt: updatedAt,
  );
}

/// Scriptable, in-memory [ProfileRepository] for F04 tests. Every PATCH
/// body is recorded so tests can assert the exact partial payload, and
/// [updateFailure]/[getFailure] make the next call fail on demand.
class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({ProfileDto? initial})
    : profile = initial ?? makeProfile();

  /// The profile as the server last returned it (applied merges included).
  ProfileDto profile;

  int getCalls = 0;
  final List<Map<String, Object?>> updates = <Map<String, Object?>>[];

  /// When set, `GET /profile` answers with this failure instead.
  AppFailure? getFailure;

  /// When set, `PATCH /profile` answers with this failure and the body
  /// is still recorded (the request went out, the server refused).
  AppFailure? updateFailure;

  @override
  Future<ApiResult<ProfileDto>> getProfile() async {
    getCalls++;
    final AppFailure? failure = getFailure;
    if (failure != null) return ApiErr<ProfileDto>(failure: failure);
    return ApiOk<ProfileDto>(data: profile);
  }

  @override
  Future<ApiResult<ProfileDto>> updateProfile(
    Map<String, Object?> fields,
  ) async {
    updates.add(Map<String, Object?>.of(fields));
    final AppFailure? failure = updateFailure;
    if (failure != null) return ApiErr<ProfileDto>(failure: failure);
    profile = _merge(profile, fields);
    return ApiOk<ProfileDto>(data: profile);
  }

  /// Applies a partial PATCH the way the server would: present keys
  /// replace, absent keys stay untouched.
  static ProfileDto _merge(ProfileDto base, Map<String, Object?> fields) {
    return ProfileDto(
      userId: base.userId,
      email: base.email,
      phone: base.phone,
      name: fields.containsKey('name') ? fields['name'] as String? : base.name,
      age: fields.containsKey('age') ? fields['age'] as int? : base.age,
      gender: fields.containsKey('gender')
          ? fields['gender'] as String?
          : base.gender,
      height: fields.containsKey('height')
          ? (fields['height'] as num?)?.toDouble()
          : base.height,
      heightUnit: fields.containsKey('height_unit')
          ? fields['height_unit'] as String?
          : base.heightUnit,
      weight: fields.containsKey('weight')
          ? (fields['weight'] as num?)?.toDouble()
          : base.weight,
      weightUnit: fields.containsKey('weight_unit')
          ? fields['weight_unit'] as String?
          : base.weightUnit,
      locale: base.locale,
      timezone: base.timezone,
      createdAt: base.createdAt,
      updatedAt: base.updatedAt,
    );
  }
}
