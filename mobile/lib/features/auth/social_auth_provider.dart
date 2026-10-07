import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which provider a [SocialAuthProvider] stands for.
///
/// The wire values are the frozen `SocialLoginRequest.provider` enum:
/// `google` or `apple` only (422 otherwise).
enum SocialProviderKind { google, apple }

/// The request value for this provider.
extension SocialProviderKindApi on SocialProviderKind {
  String get apiValue => switch (this) {
    SocialProviderKind.google => 'google',
    SocialProviderKind.apple => 'apple',
  };
}

/// Outcome of asking a provider for an id token.
sealed class SocialAuthResult {
  const SocialAuthResult();
}

/// The provider produced an id token for `POST /auth/social`.
final class SocialAuthIdToken extends SocialAuthResult {
  const SocialAuthIdToken(this.idToken);

  /// The raw provider id token (1-8192 chars; body only, never a URL).
  final String idToken;
}

/// The provider cannot produce a token yet (no SDK configured). The UI
/// answers with a calm Farsi note - never an error crash.
final class SocialAuthUnavailable extends SocialAuthResult {
  const SocialAuthUnavailable();
}

/// The seam a real Google/Apple SDK plugs into in a later task.
///
/// The server validates any id token itself (signature, issuer, audience,
/// expiry - ADR-0008); the app only transports it. Apple sign-in needs the
/// iOS developer setup done on the Mac before it can be implemented.
abstract class SocialAuthProvider {
  SocialProviderKind get kind;

  /// Never throws: an unavailable SDK returns [SocialAuthUnavailable].
  Future<SocialAuthResult> acquireIdToken();
}

/// Placeholder implementation used until the SDK task arrives.
///
/// It satisfies the interface so the Google/Apple buttons are real,
/// wired, testable code paths - only the token acquisition is stubbed.
class NotConfiguredSocialAuthProvider implements SocialAuthProvider {
  const NotConfiguredSocialAuthProvider(this.kind);

  @override
  final SocialProviderKind kind;

  @override
  Future<SocialAuthResult> acquireIdToken() async {
    return const SocialAuthUnavailable();
  }
}

/// Google sign-in seam. Overridden in tests with a fake provider.
final Provider<SocialAuthProvider> googleSocialAuthProviderProvider =
    Provider<SocialAuthProvider>((Ref ref) {
      return const NotConfiguredSocialAuthProvider(SocialProviderKind.google);
    });

/// Apple sign-in seam. Overridden in tests with a fake provider.
final Provider<SocialAuthProvider> appleSocialAuthProviderProvider =
    Provider<SocialAuthProvider>((Ref ref) {
      return const NotConfiguredSocialAuthProvider(SocialProviderKind.apple);
    });
