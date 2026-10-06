import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/sign_out_bus.dart';
import 'package:test_p1/core/network/token_store.dart';

/// Secure token storage for the whole app. Overridden in tests with
/// [InMemoryTokenStore].
final Provider<TokenStore> tokenStoreProvider = Provider<TokenStore>(
  (Ref ref) => SecureTokenStore(),
);

/// Emits one event when the session is cleared after a failed refresh.
/// Screens navigate to login from here in a later task.
final Provider<SignOutBus> signOutBusProvider = Provider<SignOutBus>(
  (Ref ref) => SignOutBus(),
);

/// The single backend client. Overridden in tests with a fake adapter.
final Provider<ApiClient> apiClientProvider = Provider<ApiClient>((Ref ref) {
  final ApiClient client = ApiClient(
    tokenStore: ref.watch(tokenStoreProvider),
    onSignedOut: () => ref.read(signOutBusProvider).emit(),
  );
  ref.onDispose(client.close);
  return client;
});
