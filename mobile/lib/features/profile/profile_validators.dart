import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/l10n/gen/app_localizations.dart';

/// Why a profile field is not acceptable yet.
///
/// The rules are the frozen contract's (docs/api/profile.md): `name` 1-120
/// non-blank, `age` 0-130, `gender` one of four values, height/weight
/// range-checked **per unit** (height cm 30-300, m 0.3-3.0, in 12-120;
/// weight kg 1-500, lb 2-1100). The API only refuses values no human body
/// can have - this validator mirrors exactly that, never a judgement.
enum ProfileValidationError {
  nameEmpty,
  nameTooLong,
  ageNotANumber,
  ageOutOfRange,
  heightNotANumber,
  heightOutOfRange,
  weightNotANumber,
  weightOutOfRange,
  genderInvalid,
}

/// Farsi sentence for each validation error. UI text lives only in the
/// ARB file (rules 1).
extension ProfileValidationErrorMessages on ProfileValidationError {
  String message(AppLocalizations l10n) => switch (this) {
    ProfileValidationError.nameEmpty => l10n.profileErrorNameEmpty,
    ProfileValidationError.nameTooLong => l10n.profileErrorNameTooLong,
    ProfileValidationError.ageNotANumber => l10n.profileErrorNotANumber,
    ProfileValidationError.ageOutOfRange => l10n.profileErrorAgeRange,
    ProfileValidationError.heightNotANumber => l10n.profileErrorNotANumber,
    ProfileValidationError.heightOutOfRange => l10n.profileErrorHeightRange,
    ProfileValidationError.weightNotANumber => l10n.profileErrorNotANumber,
    ProfileValidationError.weightOutOfRange => l10n.profileErrorWeightRange,
    ProfileValidationError.genderInvalid => l10n.profileErrorGender,
  };
}

/// Pure client-side validation against the contract's rules.
///
/// Persian digits typed on a Farsi keyboard are normalized to Latin before
/// parsing, so Farsi-key input still validates - the request travels in
/// ASCII as the API expects.
class ProfileValidators {
  const ProfileValidators._();

  /// Contract limits (docs/api/profile.md).
  static const int nameMinLength = 1;
  static const int nameMaxLength = 120;
  static const int ageMin = 0;
  static const int ageMax = 130;

  /// Units, in contract order.
  static const List<String> heightUnits = <String>['cm', 'm', 'in'];
  static const List<String> weightUnits = <String>['kg', 'lb'];

  /// Gender values, in contract order (open enum: unknown values must
  /// fall through to a default arm in the UI).
  static const List<String> genders = <String>[
    'female',
    'male',
    'other',
    'prefer_not_to_say',
  ];

  /// Per-unit physically-possible ranges from the contract.
  static const Map<String, (double, double)> heightRanges =
      <String, (double, double)>{
        'cm': (30, 300),
        'm': (0.3, 3.0),
        'in': (12, 120),
      };
  static const Map<String, (double, double)> weightRanges =
      <String, (double, double)>{'kg': (1, 500), 'lb': (2, 1100)};

  /// Trims surrounding whitespace; blank is rejected by the contract.
  static String normalize(String raw) => raw.trim();

  /// Returns the error to show for [raw], or null when acceptable.
  /// An empty/whitespace [raw] clears the field and is valid.
  static ProfileValidationError? name(String raw) {
    final String value = normalize(raw);
    if (value.isEmpty) return null; // clearing: allowed (null clears)
    if (value.length < nameMinLength) return ProfileValidationError.nameEmpty;
    if (value.length > nameMaxLength) {
      return ProfileValidationError.nameTooLong;
    }
    return null;
  }

  /// Age in completed years, 0-130. Empty clears the field.
  static ProfileValidationError? age(String raw) {
    final String value = PersianNumbers.toLatin(normalize(raw));
    if (value.isEmpty) return null;
    final int? parsed = int.tryParse(value);
    if (parsed == null) return ProfileValidationError.ageNotANumber;
    if (parsed < ageMin || parsed > ageMax) {
      return ProfileValidationError.ageOutOfRange;
    }
    return null;
  }

  /// Parses the age that [age] already accepted.
  static int? parseAge(String raw) =>
      int.tryParse(PersianNumbers.toLatin(normalize(raw)));

  /// Height for [unit], range-checked per unit. Empty clears the field.
  static ProfileValidationError? height(String raw, {required String unit}) {
    return _measurement(
      raw,
      unit: unit,
      ranges: heightRanges,
      notANumber: ProfileValidationError.heightNotANumber,
      outOfRange: ProfileValidationError.heightOutOfRange,
    );
  }

  /// Weight for [unit], range-checked per unit. Empty clears the field.
  static ProfileValidationError? weight(String raw, {required String unit}) {
    return _measurement(
      raw,
      unit: unit,
      ranges: weightRanges,
      notANumber: ProfileValidationError.weightNotANumber,
      outOfRange: ProfileValidationError.weightOutOfRange,
    );
  }

  /// Parses a measurement that [height]/[weight] already accepted.
  static double? parseMeasurement(String raw) {
    final String value = PersianNumbers.toLatin(normalize(raw));
    if (value.isEmpty) return null;
    return double.tryParse(value);
  }

  static ProfileValidationError? _measurement(
    String raw, {
    required String unit,
    required Map<String, (double, double)> ranges,
    required ProfileValidationError notANumber,
    required ProfileValidationError outOfRange,
  }) {
    final String value = PersianNumbers.toLatin(normalize(raw));
    if (value.isEmpty) return null; // clearing: both halves go as null
    final double? parsed = double.tryParse(value);
    if (parsed == null) return notANumber;
    final (double, double)? range = ranges[unit];
    if (range == null) return outOfRange; // unknown unit: never send it
    if (parsed < range.$1 || parsed > range.$2) return outOfRange;
    return null;
  }
}
