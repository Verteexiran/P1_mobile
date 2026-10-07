import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/auth_dtos.dart';
import 'package:test_p1/features/auth/auth_failure.dart';
import 'package:test_p1/features/auth/auth_repository.dart';
import 'package:test_p1/features/auth/auth_validators.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/auth/social_auth_provider.dart';

/// The contract's resend cooldown: 60 seconds (docs/api/auth.md).
const int otpResendCooldownSeconds = 60;

/// State of the sign-up form action.
class SignUpState {
  const SignUpState({
    this.pending = false,
    this.succeeded = false,
    this.failure,
  });

  final bool pending;
  final bool succeeded;
  final AuthFailure? failure;
}

/// Runs `POST /auth/signup` and hands the verification challenge to the
/// OTP screen on success. Widgets never call the repository directly.
class SignUpController extends Notifier<SignUpState> {
  @override
  SignUpState build() => const SignUpState();

  /// Returns true when the code was sent (the UI may navigate to verify).
  Future<bool> submit({
    required String identifier,
    required bool isEmail,
    required String password,
  }) async {
    if (state.pending) return false;
    // Defensive local guard: the form validates first, the controller
    // never sends something the contract would reject with 422.
    final AuthValidationError? idError = AuthValidators.identifier(
      identifier,
      isEmail: isEmail,
    );
    final AuthValidationError? pwError = AuthValidators.password(password);
    if (idError != null || pwError != null) {
      state = SignUpState(
        failure: AuthFailure.validation(
          fieldErrors: <String>[
            if (idError != null) isEmail ? 'email' : 'phone',
            if (pwError != null) 'password',
          ],
        ),
      );
      return false;
    }
    state = const SignUpState(pending: true);
    final AuthIdentifier id = isEmail
        ? AuthIdentifier.email(AuthValidators.normalize(identifier))
        : AuthIdentifier.phone(AuthValidators.normalize(identifier));
    final ApiResult<SignupResponseDto> result = await ref
        .read(authRepositoryProvider)
        .signUp(identifier: id, password: password);
    switch (result) {
      case ApiOk<SignupResponseDto>(:final SignupResponseDto data):
        ref
            .read(otpProvider.notifier)
            .begin(challenge: data.verification, identifier: id);
        state = const SignUpState(succeeded: true);
        return true;
      case ApiErr<SignupResponseDto>(:final AppFailure failure):
        state = SignUpState(
          failure: AuthFailure.from(failure, endpoint: AuthEndpoint.signUp),
        );
        return false;
    }
  }
}

/// State of the OTP verification screen.
class OtpState {
  const OtpState({
    this.identifier = '',
    this.target = '',
    this.isEmail = true,
    this.pending = false,
    this.verified = false,
    this.resendPending = false,
    this.cooldownSeconds = 0,
    this.failure,
  });

  /// The identifier being verified (empty until [OtpController.begin]).
  final String identifier;

  /// Display target shown in the "code was sent to ..." sentence.
  final String target;
  final bool isEmail;
  final bool pending;
  final bool verified;
  final bool resendPending;

  /// Visible resend countdown, 60 -> 0.
  final int cooldownSeconds;
  final AuthFailure? failure;

  bool get ready => identifier.isNotEmpty;

  bool get canResend => ready && cooldownSeconds == 0 && !resendPending;

  OtpState copyWith({
    bool? pending,
    bool? verified,
    bool? resendPending,
    int? cooldownSeconds,
    String? target,
    AuthFailure? failure,
    bool clearFailure = false,
  }) {
    return OtpState(
      identifier: identifier,
      target: target ?? this.target,
      isEmail: isEmail,
      pending: pending ?? this.pending,
      verified: verified ?? this.verified,
      resendPending: resendPending ?? this.resendPending,
      cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }
}

/// Owns the OTP screen: the identifier handed over by sign-up, the code
/// submission, and the visible 60-second resend cooldown.
///
/// The countdown is a local courtesy timer that mirrors the backend's
/// 60 s cooldown; a server 429 with `Retry-After` re-arms it with the
/// authoritative value.
class OtpController extends Notifier<OtpState> {
  Timer? _timer;

  @override
  OtpState build() {
    ref.onDispose(() => _timer?.cancel());
    return const OtpState();
  }

  /// Called by the sign-up controller with the fresh challenge.
  void begin({
    required VerificationChallengeDto challenge,
    required AuthIdentifier identifier,
  }) {
    state = OtpState(
      identifier: identifier.value,
      isEmail: identifier.isEmail,
      target: challenge.target.isNotEmpty ? challenge.target : identifier.value,
      cooldownSeconds: otpResendCooldownSeconds,
    );
    _startTicker();
  }

  /// Consumes the 6-digit code; on success the tokens are stored and the
  /// session gate opens (the router navigates to Home by itself).
  Future<bool> verify(String rawCode) async {
    if (state.pending || !state.ready) return false;
    final String code = AuthValidators.normalize(rawCode);
    if (AuthValidators.code(code) != null) {
      state = state.copyWith(
        failure: AuthFailure.validation(fieldErrors: const <String>['code']),
      );
      return false;
    }
    state = state.copyWith(pending: true, clearFailure: true);
    final ApiResult<SessionResponseDto> result = await ref
        .read(authRepositoryProvider)
        .verify(identifier: _identifier(), code: code);
    switch (result) {
      case ApiOk<SessionResponseDto>(:final SessionResponseDto data):
        await ref
            .read(sessionControllerProvider.notifier)
            .signIn(
              accessToken: data.tokens.accessToken,
              refreshToken: data.tokens.refreshToken,
            );
        state = state.copyWith(
          pending: false,
          verified: true,
          clearFailure: true,
        );
        return true;
      case ApiErr<SessionResponseDto>(:final AppFailure failure):
        state = state.copyWith(
          pending: false,
          failure: AuthFailure.from(failure, endpoint: AuthEndpoint.verify),
        );
        return false;
    }
  }

  /// Asks for a fresh code. Blocked while the cooldown is running - the
  /// backend would answer 429 anyway, and the button is disabled too.
  Future<bool> resend() async {
    if (!state.canResend) return false;
    state = state.copyWith(resendPending: true, clearFailure: true);
    final ApiResult<VerificationChallengeDto> result = await ref
        .read(authRepositoryProvider)
        .resendCode(identifier: _identifier());
    switch (result) {
      case ApiOk<VerificationChallengeDto>(
        :final VerificationChallengeDto data,
      ):
        state = state.copyWith(
          resendPending: false,
          cooldownSeconds: otpResendCooldownSeconds,
          target: data.target.isNotEmpty ? data.target : state.target,
        );
        _startTicker();
        return true;
      case ApiErr<VerificationChallengeDto>(:final AppFailure failure):
        final AuthFailure authFailure = AuthFailure.from(
          failure,
          endpoint: AuthEndpoint.resend,
        );
        final int retry = authFailure.retryAfterSeconds ?? 0;
        state = state.copyWith(
          resendPending: false,
          failure: authFailure,
          cooldownSeconds: retry > 0 ? retry : state.cooldownSeconds,
        );
        if (retry > 0) _startTicker();
        return false;
    }
  }

  /// One countdown second. Called by the timer and directly by tests.
  @visibleForTesting
  void tick() {
    if (state.cooldownSeconds <= 0) {
      _timer?.cancel();
      return;
    }
    final int next = state.cooldownSeconds - 1;
    state = state.copyWith(cooldownSeconds: next);
    if (next == 0) _timer?.cancel();
  }

  void _startTicker() {
    _timer?.cancel();
    if (state.cooldownSeconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer _) => tick());
  }

  AuthIdentifier _identifier() => state.isEmail
      ? AuthIdentifier.email(state.identifier)
      : AuthIdentifier.phone(state.identifier);
}

/// State of the login form action.
class LoginState {
  const LoginState({
    this.pending = false,
    this.succeeded = false,
    this.failure,
  });

  final bool pending;
  final bool succeeded;
  final AuthFailure? failure;
}

/// Runs `POST /auth/login`; success stores the tokens and opens the gate.
class LoginController extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  Future<bool> submit({
    required String identifier,
    required bool isEmail,
    required String password,
  }) async {
    if (state.pending) return false;
    final AuthValidationError? idError = AuthValidators.identifier(
      identifier,
      isEmail: isEmail,
    );
    if (idError != null || AuthValidators.password(password) != null) {
      state = LoginState(
        failure: AuthFailure.validation(
          fieldErrors: const <String>['password'],
        ),
      );
      return false;
    }
    state = const LoginState(pending: true);
    final AuthIdentifier id = isEmail
        ? AuthIdentifier.email(AuthValidators.normalize(identifier))
        : AuthIdentifier.phone(AuthValidators.normalize(identifier));
    final ApiResult<SessionResponseDto> result = await ref
        .read(authRepositoryProvider)
        .login(identifier: id, password: password);
    switch (result) {
      case ApiOk<SessionResponseDto>(:final SessionResponseDto data):
        await ref
            .read(sessionControllerProvider.notifier)
            .signIn(
              accessToken: data.tokens.accessToken,
              refreshToken: data.tokens.refreshToken,
            );
        state = const LoginState(succeeded: true);
        return true;
      case ApiErr<SessionResponseDto>(:final AppFailure failure):
        state = LoginState(
          failure: AuthFailure.from(failure, endpoint: AuthEndpoint.login),
        );
        return false;
    }
  }
}

/// State of the social sign-in attempt.
class SocialState {
  const SocialState({this.pending = false, this.failure});

  final bool pending;
  final AuthFailure? failure;
}

/// Drives the [SocialAuthProvider] interface: acquire an id token, send it
/// to `POST /auth/social`, store the session. When the provider is not
/// configured (today's state for both Google and Apple) the state carries
/// a calm, localized notice instead of any error.
class SocialSignInController extends Notifier<SocialState> {
  @override
  SocialState build() => const SocialState();

  Future<void> signIn(SocialProviderKind kind) async {
    if (state.pending) return;
    state = const SocialState(pending: true);
    final SocialAuthProvider provider = ref.read(
      kind == SocialProviderKind.google
          ? googleSocialAuthProviderProvider
          : appleSocialAuthProviderProvider,
    );
    final SocialAuthResult acquired = await provider.acquireIdToken();
    switch (acquired) {
      case SocialAuthUnavailable():
        state = SocialState(failure: AuthFailure.socialNotConfigured(kind));
      case SocialAuthIdToken(:final String idToken):
        final ApiResult<SessionResponseDto> result = await ref
            .read(authRepositoryProvider)
            .socialLogin(provider: kind.apiValue, idToken: idToken);
        switch (result) {
          case ApiOk<SessionResponseDto>(:final SessionResponseDto data):
            await ref
                .read(sessionControllerProvider.notifier)
                .signIn(
                  accessToken: data.tokens.accessToken,
                  refreshToken: data.tokens.refreshToken,
                );
            state = const SocialState();
          case ApiErr<SessionResponseDto>(:final AppFailure failure):
            state = SocialState(
              failure: AuthFailure.from(failure, endpoint: AuthEndpoint.social),
            );
        }
    }
  }
}

/// Sign-up form. Overridden in tests with a fake repository.
final NotifierProvider<SignUpController, SignUpState> signUpProvider =
    NotifierProvider<SignUpController, SignUpState>(SignUpController.new);

/// OTP screen. Overridden in tests with a fake repository.
final NotifierProvider<OtpController, OtpState> otpProvider =
    NotifierProvider<OtpController, OtpState>(OtpController.new);

/// Login form. Overridden in tests with a fake repository.
final NotifierProvider<LoginController, LoginState> loginProvider =
    NotifierProvider<LoginController, LoginState>(LoginController.new);

/// Social buttons. Overridden in tests with a fake repository.
final NotifierProvider<SocialSignInController, SocialState>
socialSignInProvider = NotifierProvider<SocialSignInController, SocialState>(
  SocialSignInController.new,
);
