import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/auth_dtos.dart';
import 'package:test_p1/features/auth/auth_repository.dart';
import 'package:test_p1/features/auth/auth_validators.dart';

/// State of the change-password form.
class ChangePasswordState {
  const ChangePasswordState({
    this.pending = false,
    this.succeeded = false,
    this.failure,
    this.wrongCurrent = false,
  });

  final bool pending;
  final bool succeeded;
  final AppFailure? failure;

  /// True when the server said 401: the current password is wrong.
  final bool wrongCurrent;
}

/// Changes the password (`POST /auth/password/change`).
///
/// The server revokes every other session; this one keeps working.
/// A 401 maps to [ChangePasswordState.wrongCurrent] with its own Farsi
/// wording - it means the current password is wrong, not an expired
/// session (the bearer is attached, so an expired token refreshes first).
class ChangePasswordController extends Notifier<ChangePasswordState> {
  @override
  ChangePasswordState build() => const ChangePasswordState();

  /// Clears a previous attempt's outcome so a reopened form starts
  /// fresh. Never interrupts an attempt that is still in flight.
  void reset() {
    if (state.pending) return;
    state = const ChangePasswordState();
  }

  /// Returns true when the password changed and the UI may pop.
  Future<bool> submit({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (state.pending) return false;
    if (AuthValidators.password(newPassword) != null ||
        currentPassword.isEmpty) {
      state = const ChangePasswordState(failure: ValidationFailure());
      return false;
    }
    state = const ChangePasswordState(pending: true);
    final ApiResult<OkResponseDto> result = await ref
        .read(authRepositoryProvider)
        .changePassword(
          currentPassword: currentPassword,
          newPassword: newPassword,
        );
    switch (result) {
      case ApiOk<OkResponseDto>():
        state = const ChangePasswordState(succeeded: true);
        return true;
      case ApiErr<OkResponseDto>(:final AppFailure failure):
        state = ChangePasswordState(
          failure: failure,
          wrongCurrent: failure is UnauthorizedFailure,
        );
        return false;
    }
  }
}

/// The change-password form. Overridden in tests with a fake repository.
final NotifierProvider<ChangePasswordController, ChangePasswordState>
changePasswordProvider =
    NotifierProvider<ChangePasswordController, ChangePasswordState>(
      ChangePasswordController.new,
    );
