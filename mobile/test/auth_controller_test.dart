import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/auth_dtos.dart';
import 'package:test_p1/core/network/dtos.dart';
import 'package:test_p1/core/network/providers.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/features/auth/auth_controller.dart';
import 'package:test_p1/features/auth/auth_failure.dart';
import 'package:test_p1/features/auth/auth_repository.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/auth/social_auth_provider.dart';

import 'fake_auth_repository.dart';

/// A [SocialAuthProvider] double answering from a script.
class FakeSocialAuthProvider implements SocialAuthProvider {
  FakeSocialAuthProvider(this.kind, this.result);

  @override
  final SocialProviderKind kind;

  final SocialAuthResult result;

  @override
  Future<SocialAuthResult> acquireIdToken() async => result;
}

SessionResponseDto sessionFixture({
  int id = 7,
  String email = 'sara@example.com',
  String phone = '',
  String access = 'access-1',
  String refresh = 'refresh-1',
}) {
  return SessionResponseDto(
    user: AuthUserDto(id: id, email: email, phone: phone, displayName: 'Sara'),
    tokens: TokenPairDto(
      accessToken: access,
      refreshToken: refresh,
      tokenType: 'bearer',
      expiresIn: 900,
      refreshExpiresIn: 2592000,
    ),
  );
}

SignupResponseDto signupFixture({
  String status = 'pending_verification',
  String channel = 'email',
  String target = 'sara@example.com',
  int id = 7,
  String email = 'sara@example.com',
  String phone = '',
}) {
  return SignupResponseDto(
    status: status,
    user: AuthUserDto(id: id, email: email, phone: phone, displayName: 'Sara'),
    verification: VerificationChallengeDto(
      channel: channel,
      target: target,
      expiresInSeconds: 300,
    ),
  );
}

void main() {
  group('Auth controllers (fake repository)', () {
    late ProviderContainer scope;
    late FakeAuthRepository fakeRepo;
    late InMemoryTokenStore tokens;

    setUp(() {
      fakeRepo = FakeAuthRepository();
      tokens = InMemoryTokenStore();
      scope = ProviderContainer.test(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
          tokenStoreProvider.overrideWithValue(tokens),
        ],
      );
    });

    void answer<T>(ApiResult<T> result) => fakeRepo.queue<T>(result);

    // ---- Sign-up ----

    test('signUp with email succeeds, hands the challenge to OTP', () async {
      answer(ApiOk<SignupResponseDto>(data: signupFixture()));

      final SignUpController controller = scope.read(signUpProvider.notifier);
      final bool ok = await controller.submit(
        identifier: 'sara@example.com',
        isEmail: true,
        password: 'SuperSecret1',
      );

      expect(ok, true);
      final SignUpState state = scope.read(signUpProvider);
      expect(state.succeeded, true);
      expect(state.failure, isNull);
      expect(fakeRepo.count('signUp'), 1);
      final Map<String, Object?>? args = fakeRepo.lastArgs('signUp');
      expect(args!['identifier.value'], 'sara@example.com');
      expect(args['identifier.isEmail'], true);
      expect(args['password'], 'SuperSecret1');

      final otp = scope.read(otpProvider);
      expect(otp.identifier, 'sara@example.com');
      expect(otp.isEmail, true);
      expect(otp.target, 'sara@example.com');
      expect(otp.cooldownSeconds, otpResendCooldownSeconds);
    });

    test('signUp with phone succeeds, hands the challenge to OTP', () async {
      answer(
        ApiOk<SignupResponseDto>(
          data: signupFixture(
            channel: 'sms',
            target: '+989121234567',
            id: 11,
            email: '',
            phone: '+989121234567',
          ),
        ),
      );

      final SignUpController controller = scope.read(signUpProvider.notifier);
      final bool ok = await controller.submit(
        identifier: '+989121234567',
        isEmail: false,
        password: 'SuperSecret1',
      );

      expect(ok, true);
      final otp = scope.read(otpProvider);
      expect(otp.identifier, '+989121234567');
      expect(otp.isEmail, false);
      expect(otp.target, '+989121234567');
      expect(fakeRepo.count('signUp'), 1);
    });

    test('form rejects invalid input before calling the repository', () async {
      final SignUpController controller = scope.read(signUpProvider.notifier);
      final bool ok = await controller.submit(
        identifier: 'sara@example.com',
        isEmail: true,
        password: 'short',
      );
      // Local validation guard: 'short' is under 8 chars, nothing travels.
      expect(ok, false);
      expect(
        scope.read(signUpProvider).failure?.kind,
        AuthFailureKind.validation,
      );
      expect(fakeRepo.count('signUp'), 0);
    });

    test('signUp maps a conflict to the already-registered message', () async {
      answer(const ApiErr<SignupResponseDto>(failure: ConflictFailure()));

      final SignUpController controller = scope.read(signUpProvider.notifier);
      final bool ok = await controller.submit(
        identifier: 'sara@example.com',
        isEmail: true,
        password: 'SuperSecret1',
      );

      expect(ok, false);
      expect(
        scope.read(signUpProvider).failure?.kind,
        AuthFailureKind.conflict,
      );
    });

    test('a second submit while pending is ignored', () async {
      answer(ApiOk<SignupResponseDto>(data: signupFixture()));

      final SignUpController controller = scope.read(signUpProvider.notifier);
      final Future<bool> first = controller.submit(
        identifier: 'sara@example.com',
        isEmail: true,
        password: 'SuperSecret1',
      );
      final bool second = await controller.submit(
        identifier: 'sara@example.com',
        isEmail: true,
        password: 'SuperSecret1',
      );
      expect(second, false);
      expect(await first, true);
      expect(fakeRepo.count('signUp'), 1);
    });
    // ---- OTP ----

    test('verify with the correct code signs in and opens the gate', () async {
      answer(ApiOk<SessionResponseDto>(data: sessionFixture()));
      // 'identifier' is runtime state, so the challenge cannot be const here.
      // ignore_for_file: prefer_const_constructors
      scope
          .read(otpProvider.notifier)
          .begin(
            challenge: VerificationChallengeDto(
              channel: 'email',
              target: 'sara@example.com',
              expiresInSeconds: 300,
            ),
            identifier: AuthIdentifier.email('sara@example.com'),
          );

      final OtpController controller = scope.read(otpProvider.notifier);
      final bool ok = await controller.verify('123456');

      expect(ok, true);
      final OtpState okState = scope.read(otpProvider);
      expect(okState.verified, true);
      expect(okState.failure, isNull);

      final SessionStatus sessionState = scope.read(sessionControllerProvider);
      expect(sessionState, SessionStatus.signedIn);
      expect(await tokens.readAccess(), 'access-1');
      expect(await tokens.readRefresh(), 'refresh-1');
      expect(fakeRepo.lastArgs('verify')!['code'], '123456');
    });

    test('verify with wrong OTP shows a clear message', () async {
      answer(const ApiErr<SessionResponseDto>(failure: UnauthorizedFailure()));
      scope
          .read(otpProvider.notifier)
          .begin(
            challenge: VerificationChallengeDto(
              channel: 'email',
              target: 'sara@example.com',
              expiresInSeconds: 300,
            ),
            identifier: AuthIdentifier.email('sara@example.com'),
          );

      final OtpController controller = scope.read(otpProvider.notifier);
      final bool ok = await controller.verify('000000');

      expect(ok, false);
      final OtpState state = scope.read(otpProvider);
      expect(state.verified, false);
      expect(state.failure?.kind, AuthFailureKind.wrongCode);
      expect(
        scope.read(sessionControllerProvider),
        isNot(SessionStatus.signedIn),
      );
    });

    test('verify with invalid code shows a local validation error', () async {
      scope
          .read(otpProvider.notifier)
          .begin(
            challenge: VerificationChallengeDto(
              channel: 'email',
              target: 'sara@example.com',
              expiresInSeconds: 300,
            ),
            identifier: AuthIdentifier.email('sara@example.com'),
          );

      final OtpController controller = scope.read(otpProvider.notifier);
      final bool rejected = await controller.verify('123');
      expect(rejected, false);
      expect(controller.state.failure?.kind, AuthFailureKind.validation);
      expect(fakeRepo.count('verify'), 0);
    });

    test('resend blocked during the 60 s cooldown, then re-enables', () async {
      // A resend response, consumed by the later resend() call.
      answer(
        const ApiOk<VerificationChallengeDto>(
          data: VerificationChallengeDto(
            channel: 'email',
            target: 'sara@example.com',
            expiresInSeconds: 300,
          ),
        ),
      );
      // The sign-up answer, consumed first.
      answer(ApiOk<SignupResponseDto>(data: signupFixture()));

      final bool signed = await scope
          .read(signUpProvider.notifier)
          .submit(
            identifier: 'sara@example.com',
            isEmail: true,
            password: 'SuperSecret1',
          );
      expect(signed, true);
      OtpState otp = scope.read(otpProvider);
      expect(otp.cooldownSeconds, otpResendCooldownSeconds);
      expect(otp.canResend, false);

      final OtpController controller = scope.read(otpProvider.notifier);
      for (int i = 0; i < otpResendCooldownSeconds; i++) {
        controller.tick();
      }
      expect(scope.read(otpProvider).canResend, true);

      final bool sent = await controller.resend();
      expect(sent, true);
      otp = scope.read(otpProvider);
      expect(otp.canResend, false);
      expect(fakeRepo.count('resendCode'), 1);
      expect(scope.read(otpProvider).cooldownSeconds, otpResendCooldownSeconds);
    });

    test('resend during cooldown never calls the repository', () async {
      answer(ApiOk<SignupResponseDto>(data: signupFixture()));

      final bool signed = await scope
          .read(signUpProvider.notifier)
          .submit(
            identifier: 'sara@example.com',
            isEmail: true,
            password: 'SuperSecret1',
          );
      expect(signed, true);

      final bool sent = await scope.read(otpProvider.notifier).resend();
      expect(sent, false);
      expect(fakeRepo.count('resendCode'), 0);
    });

    test('resend maps 429 to the rate-limited message', () async {
      answer(
        const ApiErr<VerificationChallengeDto>(
          failure: RateLimitedFailure(retryAfterSeconds: 25),
        ),
      );
      answer(ApiOk<SignupResponseDto>(data: signupFixture()));

      final bool signed = await scope
          .read(signUpProvider.notifier)
          .submit(
            identifier: 'sara@example.com',
            isEmail: true,
            password: 'SuperSecret1',
          );
      expect(signed, true);

      final OtpController controller = scope.read(otpProvider.notifier);
      for (int i = 0; i < otpResendCooldownSeconds; i++) {
        controller.tick();
      }

      final bool sent = await controller.resend();
      expect(sent, false);
      final OtpState state = scope.read(otpProvider);
      expect(state.failure?.kind, AuthFailureKind.rateLimited);
      expect(state.failure?.retryAfterSeconds, 25);
    });

    // ---- Login ----

    test('login succeeds, stores tokens, opens the gate', () async {
      answer(ApiOk<SessionResponseDto>(data: sessionFixture()));

      final LoginController controller = scope.read(loginProvider.notifier);
      final bool ok = await controller.submit(
        identifier: 'sara@example.com',
        isEmail: true,
        password: 'SuperSecret1',
      );

      expect(ok, true);
      final LoginState state = scope.read(loginProvider);
      expect(state.succeeded, true);
      expect(state.failure, isNull);
      expect(scope.read(sessionControllerProvider), SessionStatus.signedIn);
      expect(await tokens.readAccess(), 'access-1');
      expect(fakeRepo.count('login'), 1);
      expect(
        fakeRepo.lastArgs('login')!['identifier.value'],
        'sara@example.com',
      );
    });

    test('login maps 401 to the invalid-credentials message', () async {
      answer(const ApiErr<SessionResponseDto>(failure: UnauthorizedFailure()));

      final LoginController controller = scope.read(loginProvider.notifier);
      final bool ok = await controller.submit(
        identifier: 'sara@example.com',
        isEmail: true,
        password: 'WrongPassword1',
      );

      expect(ok, false);
      expect(
        scope.read(loginProvider).failure?.kind,
        AuthFailureKind.invalidCredentials,
      );
      expect(
        scope.read(sessionControllerProvider),
        isNot(SessionStatus.signedIn),
      );
    });

    test('login validates the form locally before calling', () async {
      final LoginController controller = scope.read(loginProvider.notifier);
      final bool ok = await controller.submit(
        identifier: 'not-an-email',
        isEmail: true,
        password: 'SuperSecret1',
      );

      expect(ok, false);
      expect(
        scope.read(loginProvider).failure?.kind,
        AuthFailureKind.validation,
      );
      expect(fakeRepo.count('login'), 0);
    });

    // ---- Social ----

    test('social sign-in succeeds and opens the gate', () async {
      scope = ProviderContainer.test(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
          tokenStoreProvider.overrideWithValue(tokens),
          googleSocialAuthProviderProvider.overrideWithValue(
            FakeSocialAuthProvider(
              SocialProviderKind.google,
              const SocialAuthIdToken('google-id-token'),
            ),
          ),
        ],
      );
      answer(ApiOk<SessionResponseDto>(data: sessionFixture()));

      await scope
          .read(socialSignInProvider.notifier)
          .signIn(SocialProviderKind.google);

      final SocialState state = scope.read(socialSignInProvider);
      expect(state.pending, false);
      expect(state.failure, isNull);
      expect(scope.read(sessionControllerProvider), SessionStatus.signedIn);
      expect(fakeRepo.count('socialLogin'), 1);
      expect(fakeRepo.lastArgs('socialLogin')!['provider'], 'google');
    });

    test('social sign-in without an SDK shows the calm notice', () async {
      await scope
          .read(socialSignInProvider.notifier)
          .signIn(SocialProviderKind.apple);

      final SocialState state = scope.read(socialSignInProvider);
      expect(state.pending, false);
      expect(state.failure?.kind, AuthFailureKind.notConfigured);
      expect(state.failure?.provider, SocialProviderKind.apple);
      expect(fakeRepo.count('socialLogin'), 0);
    });

    test('social sign-in maps 409 to sign-in-with-password', () async {
      scope = ProviderContainer.test(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
          tokenStoreProvider.overrideWithValue(tokens),
          googleSocialAuthProviderProvider.overrideWithValue(
            FakeSocialAuthProvider(
              SocialProviderKind.google,
              const SocialAuthIdToken('google-id-token'),
            ),
          ),
        ],
      );
      answer(const ApiErr<SessionResponseDto>(failure: ConflictFailure()));

      await scope
          .read(socialSignInProvider.notifier)
          .signIn(SocialProviderKind.google);

      expect(
        scope.read(socialSignInProvider).failure?.kind,
        AuthFailureKind.socialConflict,
      );
      expect(
        scope.read(sessionControllerProvider),
        isNot(SessionStatus.signedIn),
      );
    });

    // ---- Logout ----

    test('signOut clears storage and closes the gate', () async {
      answer(
        const ApiOk<OkResponseDto>(
          data: OkResponseDto(status: 'ok', message: 'signed out'),
        ),
      );
      answer(ApiOk<SessionResponseDto>(data: sessionFixture()));

      final bool ok = await scope
          .read(loginProvider.notifier)
          .submit(
            identifier: 'sara@example.com',
            isEmail: true,
            password: 'SuperSecret1',
          );
      expect(ok, true);
      expect(scope.read(sessionControllerProvider), SessionStatus.signedIn);

      await scope.read(sessionControllerProvider.notifier).signOut();

      expect(scope.read(sessionControllerProvider), SessionStatus.signedOut);
      expect(await tokens.readAccess(), isNull);
      expect(await tokens.readRefresh(), isNull);
      expect(fakeRepo.count('logout'), 1);
    });

    test('signOut works offline: the gate closes anyway', () async {
      fakeRepo.queue(const ApiErr<OkResponseDto>(failure: NetworkFailure()));
      answer(ApiOk<SessionResponseDto>(data: sessionFixture()));

      final bool ok = await scope
          .read(loginProvider.notifier)
          .submit(
            identifier: 'sara@example.com',
            isEmail: true,
            password: 'SuperSecret1',
          );
      expect(ok, true);

      await scope.read(sessionControllerProvider.notifier).signOut();

      expect(scope.read(sessionControllerProvider), SessionStatus.signedOut);
      expect(await tokens.readAccess(), isNull);
    });
  });
}
