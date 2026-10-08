import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/database/local_database.dart';
import 'package:test_p1/core/network/providers.dart';
import 'package:test_p1/core/network/sign_out_bus.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/features/auth/auth_repository.dart';
import 'package:test_p1/features/records/data/records_owner.dart';

/// Where the user is in the sign-in lifecycle.
enum SessionStatus {
  /// Tokens exist in secure storage but have not been read yet. The
  /// router treats this as "gate closed": protected content is never
  /// shown before the session is confirmed.
  restoring,

  /// No stored session - only auth screens are reachable.
  signedOut,

  /// Stored tokens found (or a fresh session was just saved).
  signedIn,
}

/// Owns the session: restores it at startup, saves it after any
/// `SessionResponse`, and tears it down on sign-out.
///
/// A forced sign-out (refresh failed) arrives through [SignOutBus] - the
/// F02 `ApiClient` clears the tokens first, then emits, so this controller
/// only has to flip the status and let the router redirect.
class SessionController extends Notifier<SessionStatus> {
  @override
  SessionStatus build() {
    final SignOutBus bus = ref.read(signOutBusProvider);
    final StreamSubscription<void> subscription = bus.stream.listen((void _) {
      // Forced sign-out (refresh failed): same local wipe as [signOut].
      unawaited(_wipeLocalRecords());
      state = SessionStatus.signedOut;
    });
    ref.onDispose(subscription.cancel);
    unawaited(restore());
    return SessionStatus.restoring;
  }

  /// Reads the stored tokens once. Access **or** refresh token present
  /// means the app reopens signed in; the F02 interceptor refreshes lazily
  /// on the first 401 if the access token has expired.
  Future<void> restore() async {
    final TokenStore store = ref.read(tokenStoreProvider);
    final String? access = await store.readAccess();
    final String? refresh = await store.readRefresh();
    // The provider may be gone by now (fast test teardown, hot restart).
    // Only resolve the startup state: a sign-in or sign-out that happened
    // while storage was being read wins.
    if (!ref.mounted) return;
    if (state != SessionStatus.restoring) return;
    state = _present(access) || _present(refresh)
        ? SessionStatus.signedIn
        : SessionStatus.signedOut;
  }

  /// Persists a fresh `SessionResponse` token pair and opens the gate.
  Future<void> signIn({
    required String accessToken,
    required String refreshToken,
  }) async {
    await ref
        .read(tokenStoreProvider)
        .save(accessToken: accessToken, refreshToken: refreshToken);
    state = SessionStatus.signedIn;
  }

  /// Signs out locally and always succeeds from the user's point of view:
  /// the server revoke is best effort (offline must still sign out).
  Future<void> signOut() async {
    try {
      await ref.read(authRepositoryProvider).logout();
    } catch (_) {
      // Transport errors never block a local sign-out (local-first).
    }
    await ref.read(tokenStoreProvider).clear();
    // Flip the gate first so sign-out state is never held hostage by local
    // storage (a storage channel can stall; the wipe below must not keep
    // the user signed in). The wipe still runs to completion before this
    // future resolves.
    state = SessionStatus.signedOut;
    await _wipeLocalRecords();
  }

  /// F05: local health records are private to the owner. Wipes the local
  /// database and the cached owner key on every sign-out (manual or
  /// forced) so the next account on this device can never read the
  /// previous owner's rows. A failed wipe never blocks the sign-out.
  Future<void> _wipeLocalRecords() async {
    try {
      await LocalDatabase.instance.deleteAll();
    } catch (_) {
      // Never block sign-out on a storage failure.
    }
    try {
      await ref.read(recordsOwnerStoreProvider).clear();
    } catch (_) {
      // Never block sign-out on a storage failure.
    }
  }

  static bool _present(String? token) => token != null && token.isNotEmpty;
}

/// The session gate. Read by the router; written by the auth controllers.
final NotifierProvider<SessionController, SessionStatus>
sessionControllerProvider = NotifierProvider<SessionController, SessionStatus>(
  SessionController.new,
);
