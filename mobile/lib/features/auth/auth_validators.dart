import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/l10n/gen/app_localizations.dart';

/// Why a form field is not acceptable yet.
///
/// The patterns are the frozen contract's (docs/api/auth.md): email
/// `^[^@\s]+@[^@\s]+\.[^@\s]+$` max 320, phone `^\+?[1-9]\d{6,14}$`
/// max 32, password 8-128 chars, code exactly 6 digits. Every message is
/// Farsi; validation never blocks typing - errors are shown on submit and
/// cleared as soon as the user edits the field again.
enum AuthValidationError {
  empty,
  invalidEmail,
  emailTooLong,
  invalidPhone,
  phoneTooLong,
  passwordTooShort,
  passwordTooLong,
  invalidCode,
}

/// Farsi sentence for each validation error. UI text lives only in the
/// ARB file (rules 1).
extension AuthValidationErrorMessages on AuthValidationError {
  String message(AppLocalizations l10n) => switch (this) {
    AuthValidationError.empty => l10n.authErrorEmpty,
    AuthValidationError.invalidEmail => l10n.authErrorInvalidEmail,
    AuthValidationError.emailTooLong => l10n.authErrorEmailTooLong,
    AuthValidationError.invalidPhone => l10n.authErrorInvalidPhone,
    AuthValidationError.phoneTooLong => l10n.authErrorPhoneTooLong,
    AuthValidationError.passwordTooShort => l10n.authErrorPasswordShort,
    AuthValidationError.passwordTooLong => l10n.authErrorPasswordLong,
    AuthValidationError.invalidCode => l10n.authErrorInvalidCode,
  };
}

/// Pure client-side validation against the contract's rules.
///
/// Persian digits typed on a Farsi keyboard are normalized to Latin
/// before matching, so a Persian 6-digit code or a Persian phone number
/// still validates - the request travels in ASCII as the API expects.
class AuthValidators {
  const AuthValidators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _phone = RegExp(r'^\+?[1-9]\d{6,14}$');
  static final RegExp _code = RegExp(r'^\d{6}$');

  static const int emailMaxLength = 320;
  static const int phoneMaxLength = 32;
  static const int passwordMinLength = 8;
  static const int passwordMaxLength = 128;

  /// Trims surrounding whitespace; the value travels as typed otherwise.
  static String normalize(String raw) => raw.trim();

  /// Returns the error to show for [raw], or null when it is acceptable.
  static AuthValidationError? email(String raw) {
    final String value = normalize(raw);
    if (value.isEmpty) return AuthValidationError.empty;
    if (value.length > emailMaxLength) return AuthValidationError.emailTooLong;
    if (!_email.hasMatch(value)) return AuthValidationError.invalidEmail;
    return null;
  }

  /// Phone validation after Persian-to-Latin digit normalization.
  static AuthValidationError? phone(String raw) {
    final String value = PersianNumbers.toLatin(normalize(raw));
    if (value.isEmpty) return AuthValidationError.empty;
    if (value.length > phoneMaxLength) return AuthValidationError.phoneTooLong;
    if (!_phone.hasMatch(value)) return AuthValidationError.invalidPhone;
    return null;
  }

  /// Password rules from the contract: 8-128 characters.
  static AuthValidationError? password(String raw) {
    if (raw.isEmpty) return AuthValidationError.empty;
    if (raw.length < passwordMinLength) {
      return AuthValidationError.passwordTooShort;
    }
    if (raw.length > passwordMaxLength) {
      return AuthValidationError.passwordTooLong;
    }
    return null;
  }

  /// The verification code: exactly six digits.
  static AuthValidationError? code(String raw) {
    final String value = PersianNumbers.toLatin(normalize(raw));
    if (value.isEmpty) return AuthValidationError.empty;
    if (!_code.hasMatch(value)) return AuthValidationError.invalidCode;
    return null;
  }

  /// Which identifier error applies, honouring the email/phone mode.
  static AuthValidationError? identifier(String raw, {required bool isEmail}) {
    return isEmail ? email(raw) : phone(raw);
  }
}
