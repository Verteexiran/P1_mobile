/// Hand-written data transfer objects for the F02 endpoints.
///
/// Only the health, readiness and auth token shapes live here. Every
/// `fromJson` reads known keys and ignores the rest, so additive backend
/// changes can never break parsing. No code generation is used.
library;

/// `GET /health` liveness probe.
class HealthDto {
  const HealthDto({
    required this.status,
    required this.app,
    required this.environment,
  });

  factory HealthDto.fromJson(Map<String, Object?> json) {
    return HealthDto(
      status: json['status'] as String? ?? '',
      app: json['app'] as String? ?? '',
      environment: json['environment'] as String? ?? '',
    );
  }

  final String status;
  final String app;
  final String environment;

  Map<String, Object?> toJson() => <String, Object?>{
    'status': status,
    'app': app,
    'environment': environment,
  };
}

/// `GET /ready` readiness probe, including the lightweight database check.
class ReadyDto {
  const ReadyDto({required this.status, required this.database});

  factory ReadyDto.fromJson(Map<String, Object?> json) {
    return ReadyDto(
      status: json['status'] as String? ?? '',
      database: json['database'] as String? ?? '',
    );
  }

  final String status;
  final String database;

  Map<String, Object?> toJson() => <String, Object?>{
    'status': status,
    'database': database,
  };
}

/// Token pair returned by login, verify and refresh. The refresh token
/// rotates on every refresh: the new value must be saved immediately.
class TokenPairDto {
  const TokenPairDto({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresIn,
    required this.refreshExpiresIn,
  });

  factory TokenPairDto.fromJson(Map<String, Object?> json) {
    return TokenPairDto(
      accessToken: json['access_token'] as String? ?? '',
      refreshToken: json['refresh_token'] as String? ?? '',
      tokenType: json['token_type'] as String? ?? 'bearer',
      expiresIn: _asInt(json['expires_in']),
      refreshExpiresIn: _asInt(json['refresh_expires_in']),
    );
  }

  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresIn;
  final int refreshExpiresIn;

  Map<String, Object?> toJson() => <String, Object?>{
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'token_type': tokenType,
    'expires_in': expiresIn,
    'refresh_expires_in': refreshExpiresIn,
  };

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}
