/// Hand-written DTOs for the frozen auth contract (docs/api/auth.md).
///
/// Shapes follow `backend/tests/contract_examples.py` exactly: every
/// `fromJson` reads the known keys and ignores the rest, so additive
/// backend changes can never break parsing (rules 4). No code generation.
library;

import 'package:test_p1/core/network/dtos.dart';

/// One half of the contract's XOR rule: an auth request carries exactly
/// one of `email` or `phone` — both or neither is `422 validation_error`.
class AuthIdentifier {
  const AuthIdentifier.email(this.value) : isEmail = true;

  const AuthIdentifier.phone(this.value) : isEmail = false;

  /// The identifier as typed (already trimmed and normalized).
  final String value;

  /// True for an email identifier, false for a phone identifier.
  final bool isEmail;

  /// The single request key for this identifier.
  String get field => isEmail ? 'email' : 'phone';
}

/// `user` block of SignupResponse/SessionResponse:
/// `{id, email, phone, display_name}`.
class AuthUserDto {
  const AuthUserDto({
    required this.id,
    required this.email,
    required this.phone,
    required this.displayName,
  });

  factory AuthUserDto.fromJson(Map<String, Object?> json) {
    return AuthUserDto(
      id: _asInt(json['id']),
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
    );
  }

  final int id;
  final String email;
  final String phone;
  final String displayName;

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}

/// `verification` block and the standalone `VerificationChallenge`:
/// `{channel, target, expires_in_seconds}`.
class VerificationChallengeDto {
  const VerificationChallengeDto({
    required this.channel,
    required this.target,
    required this.expiresInSeconds,
  });

  factory VerificationChallengeDto.fromJson(Map<String, Object?> json) {
    return VerificationChallengeDto(
      channel: json['channel'] as String? ?? '',
      target: json['target'] as String? ?? '',
      expiresInSeconds: _asInt(json['expires_in_seconds']),
    );
  }

  /// `email` or `sms` (open enum: unknown values fall through to defaults).
  final String channel;
  final String target;
  final int expiresInSeconds;

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}

/// `POST /auth/signup` 201 response (`SignupResponse`).
class SignupResponseDto {
  const SignupResponseDto({
    required this.status,
    required this.user,
    required this.verification,
  });

  factory SignupResponseDto.fromJson(Map<String, Object?> json) {
    return SignupResponseDto(
      status: json['status'] as String? ?? '',
      user: AuthUserDto.fromJson(_map(json['user'])),
      verification: VerificationChallengeDto.fromJson(
        _map(json['verification']),
      ),
    );
  }

  /// Frozen enum value: `pending_verification`.
  final String status;
  final AuthUserDto user;
  final VerificationChallengeDto verification;
}

/// `POST /auth/verify`, `/auth/login` and `/auth/social` 200 response
/// (`SessionResponse`): `{user, tokens}`.
class SessionResponseDto {
  const SessionResponseDto({required this.user, required this.tokens});

  factory SessionResponseDto.fromJson(Map<String, Object?> json) {
    return SessionResponseDto(
      user: AuthUserDto.fromJson(_map(json['user'])),
      tokens: TokenPairDto.fromJson(_map(json['tokens'])),
    );
  }

  final AuthUserDto user;
  final TokenPairDto tokens;
}

/// `OkResponse` from logout and password change:
/// `{status, message}`. The English `message` is never shown (rules 5).
class OkResponseDto {
  const OkResponseDto({required this.status, required this.message});

  factory OkResponseDto.fromJson(Map<String, Object?> json) {
    return OkResponseDto(
      status: json['status'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }

  final String status;
  final String message;
}

Map<String, Object?> _map(Object? value) {
  if (value is! Map) return <String, Object?>{};
  return <String, Object?>{
    for (final MapEntry<dynamic, dynamic> entry in value.entries)
      entry.key.toString(): entry.value,
  };
}
