import 'dart:async';

/// Broadcasts "the session was cleared" events.
///
/// [ApiClient] calls [emit] after a failed refresh cleared the tokens.
/// A `StreamProvider` or listener in a later task turns this into a login
/// navigation. Kept in its own file so tests can observe it directly.
class SignOutBus {
  final StreamController<void> _controller = StreamController<void>.broadcast();

  /// A broadcast stream of sign-out events.
  Stream<void> get stream => _controller.stream;

  /// Notifies listeners that the session was cleared.
  void emit() {
    if (!_controller.isClosed) _controller.add(null);
  }

  /// Closes the bus. Providers dispose it with the container.
  Future<void> close() => _controller.close();
}
