/// Hand-written DTOs for the frozen profile contract (docs/api/profile.md).
///
/// Every `fromJson` reads the known keys and ignores the rest, so additive
/// backend changes can never break parsing (rules 4). No code generation.
library;

/// `ProfileRead` from `GET /profile` and the `PATCH /profile` response.
///
/// All profile fields are nullable - the row is provisioned empty on first
/// read. `name` and `display_name` always carry the same value server-side
/// (ADR-0009), so only `name` is kept here. `email`/`phone` identify the
/// account and are read-only on this contract. Timestamps stay as the
/// ISO-8601 UTC strings the API sends; the UI converts them to Jalali.
class ProfileDto {
  const ProfileDto({
    required this.userId,
    required this.email,
    required this.phone,
    required this.name,
    required this.age,
    required this.gender,
    required this.height,
    required this.heightUnit,
    required this.weight,
    required this.weightUnit,
    required this.locale,
    required this.timezone,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ProfileDto.fromJson(Map<String, Object?> json) {
    return ProfileDto(
      userId: _asInt(json['user_id']),
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      name: json['name'] as String?,
      age: _asNullableInt(json['age']),
      gender: json['gender'] as String?,
      height: _asNullableDouble(json['height']),
      heightUnit: json['height_unit'] as String?,
      weight: _asNullableDouble(json['weight']),
      weightUnit: json['weight_unit'] as String?,
      locale: json['locale'] as String?,
      timezone: json['timezone'] as String?,
      createdAt: json['created_at'] as String? ?? '',
      updatedAt: json['updated_at'] as String? ?? '',
    );
  }

  /// Server-assigned identity, exposed for reference only - the app never
  /// sends it back (ADR-0002).
  final int userId;

  final String? email;
  final String? phone;

  /// Profile-facing name (`display_name` is its frozen alias).
  final String? name;

  /// Completed years, 0-130.
  final int? age;

  /// Open enum: `female`, `male`. Unknown future values fall through to
  /// the UI's default arm.
  final String? gender;

  /// Numeric height; the unit is one of `cm`, `m`, `in`.
  final double? height;
  final String? heightUnit;

  /// Numeric weight; the unit is one of `kg`, `lb`.
  final double? weight;
  final String? weightUnit;

  /// BCP-47 tag (max 16), e.g. `fa-IR`.
  final String? locale;

  /// IANA timezone name (max 64), e.g. `Asia/Tehran`.
  final String? timezone;

  /// ISO-8601 UTC audit stamps; `createdAt` never changes.
  final String createdAt;
  final String updatedAt;

  static int _asInt(Object? value) => _asNullableInt(value) ?? 0;

  static int? _asNullableInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  static double? _asNullableDouble(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return null;
  }
}

/// Returns true when every REQUIRED contract profile field is set.
bool isProfileComplete(ProfileDto profile) {
  final String? name = profile.name?.trim();
  if (name == null || name.isEmpty) return false;
  if (profile.age == null) return false;
  if (profile.gender == null ||
      !const <String>["female", "male"].contains(profile.gender)) {
    return false;
  }
  if (profile.height == null || profile.heightUnit == null) return false;
  if (profile.weight == null || profile.weightUnit == null) return false;
  return true;
}

extension ProfileCompleteness on ProfileDto {
  bool get isComplete => isProfileComplete(this);
}
