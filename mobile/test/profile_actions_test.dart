import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/auth_dtos.dart';
import 'package:test_p1/core/network/providers.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/features/auth/auth_repository.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/profile/change_password_controller.dart';

import 'fake_auth_repository.dart';

/// An [AuthRepository] whose every call fails at the transport layer -
/// the "phone went offline mid-request" case.
class OfflineAuthRepository implements AuthRepository {
  int logoutCalls = 0;

  @override
  Future<ApiResult<OkResponseDto>> logout() {
    logoutCalls++;
    throw const NetworkFailure();
  }

  @override
  Future<ApiResult<SignupResponseDto>> signUp({
    required AuthIdentifier identifier,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<ApiResult<SessionResponseDto>> verify({
    required AuthIdentifier identifier,
    required String code,
  }) => throw UnimplementedError();

  @override
  Future<ApiResult<VerificationChallengeDto>> resendCode({
    required AuthIdentifier identifier,
  }) => throw UnimplementedError();

  @override
  Future<ApiResult<SessionResponseDto>> login({
    required AuthIdentifier identifier,
    required String password,
  }) => throw UnimplementedError();

  @override
  Future<ApiResult<SessionResponseDto>> socialLogin({
    required String provider,
    required String idToken,
  }) => throw UnimplementedError();

  @override
  Future<ApiResult<OkResponseDto>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => throw UnimplementedError();
}

void main() {
  group('sign out', () {
    test('clears the local tokens even when POST /auth/logout fails', () async {
      final InMemoryTokenStore tokens = InMemoryTokenStore();
      await tokens.save(accessToken: 'access-x', refreshToken: 'refresh-x');
      final FakeAuthRepository fake = FakeAuthRepository();
      fake.queue(const ApiErr<OkResponseDto>(failure: ServerFailure()));
      final ProviderContainer container = ProviderContainer.test(
        overrides: <Override>[
          tokenStoreProvider.overrideWithValue(tokens),
          authRepositoryProvider.overrideWithValue(fake),
        ],
      );
      addTearDown(container.dispose);

      await container.read(sessionControllerProvider.notifier).signOut();

      expect(fake.count('logout'), 1);
      expect(await tokens.readAccess(), isNull);
      expect(await tokens.readRefresh(), isNull);
      expect(
        container.read(sessionControllerProvider),
        SessionStatus.signedOut,
      );
    });

    test('a thrown transport error still clears the local session', () async {
      final InMemoryTokenStore tokens = InMemoryTokenStore();
      await tokens.save(accessToken: 'access-x', refreshToken: 'refresh-x');
      final OfflineAuthRepository offline = OfflineAuthRepository();
      final ProviderContainer container = ProviderContainer.test(
        overrides: <Override>[
          tokenStoreProvider.overrideWithValue(tokens),
          authRepositoryProvider.overrideWithValue(offline),
        ],
      );
      addTearDown(container.dispose);

      await container.read(sessionControllerProvider.notifier).signOut();

      expect(offline.logoutCalls, 1);
      expect(await tokens.readAccess(), isNull);
      expect(await tokens.readRefresh(), isNull);
      expect(
        container.read(sessionControllerProvider),
        SessionStatus.signedOut,
      );
    });
  });

  group('change password', () {
    late FakeAuthRepository fake;
    late ProviderContainer container;

    setUp(() {
      fake = FakeAuthRepository();
      container = ProviderContainer.test(
        overrides: <Override>[authRepositoryProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);
    });

    test('a short new password is refused locally, with no request', () async {
      final bool ok = await container
          .read(changePasswordProvider.notifier)
          .submit(currentPassword: 'current-secret', newPassword: 'short');

      expect(ok, isFalse);
      expect(fake.count('changePassword'), 0);
      expect(
        container.read(changePasswordProvider).failure,
        isA<ValidationFailure>(),
      );
    });

    test('an empty current password is refused locally', () async {
      final bool ok = await container
          .read(changePasswordProvider.notifier)
          .submit(currentPassword: '', newPassword: 'long-enough-pass');

      expect(ok, isFalse);
      expect(fake.count('changePassword'), 0);
      expect(
        container.read(changePasswordProvider).failure,
        isA<ValidationFailure>(),
      );
    });

    test('a successful change reports succeeded and returns true', () async {
      fake.queue(
        const ApiOk<OkResponseDto>(
          data: OkResponseDto(status: 'ok', message: ''),
        ),
      );

      final bool ok = await container
          .read(changePasswordProvider.notifier)
          .submit(
            currentPassword: 'current-secret',
            newPassword: 'new-secret-1',
          );

      expect(ok, isTrue);
      expect(fake.count('changePassword'), 1);
      final ChangePasswordState state = container.read(changePasswordProvider);
      expect(state.succeeded, isTrue);
      expect(state.failure, isNull);
    });

    test('a 401 maps to the wrong-current-password flag', () async {
      fake.queue(const ApiErr<OkResponseDto>(failure: UnauthorizedFailure()));

      final bool ok = await container
          .read(changePasswordProvider.notifier)
          .submit(
            currentPassword: 'wrong-current',
            newPassword: 'new-secret-1',
          );

      expect(ok, isFalse);
      final ChangePasswordState state = container.read(changePasswordProvider);
      expect(state.wrongCurrent, isTrue);
      expect(state.failure, isA<UnauthorizedFailure>());
    });

    test('reset clears a previous outcome for a reopened form', () async {
      fake.queue(const ApiErr<OkResponseDto>(failure: UnauthorizedFailure()));
      await container
          .read(changePasswordProvider.notifier)
          .submit(currentPassword: 'wrong', newPassword: 'new-secret-1');
      expect(container.read(changePasswordProvider).failure, isNotNull);

      container.read(changePasswordProvider.notifier).reset();

      final ChangePasswordState state = container.read(changePasswordProvider);
      expect(state.failure, isNull);
      expect(state.wrongCurrent, isFalse);
      expect(state.pending, isFalse);
      expect(state.succeeded, isFalse);
    });
  });
}
