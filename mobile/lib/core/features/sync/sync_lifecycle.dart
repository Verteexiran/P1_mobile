/// Triggers that start a sync run (app start, sign-in, foreground).
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/sync/sync_controller.dart';
import 'package:test_p1/core/features/sync/sync_providers.dart';
import 'package:test_p1/features/auth/session_controller.dart';

/// Starts runs through the controller. The session gate blocks runs while
/// signed out; the controller reports `signedIn:false` instead of silence.
class SyncLifecycle {
  const SyncLifecycle._();

  static ProviderContainer? _container;
  static WidgetRef? _scope;

  static void bindContainer(ProviderContainer container) {
    _container = container;
  }

  /// Preferred trigger path: reads through the widget scope bound by the
  /// app shell. Falls back to [bindContainer] when the scope is unbound.
  static void setScope(WidgetRef ref) => _scope = ref;

  static void on(SyncRunTrigger trigger) {
    if (SyncController.debugSuppressAutoSync) {
      return;
    }
    final WidgetRef? scope = _scope;
    if (scope != null) {
      try {
        scope.read(syncControllerProvider.notifier).run(trigger: trigger);
        return;
      } catch (_) {
        // Fall through to the container path.
      }
    }
    final ProviderContainer? container = _container;
    if (container == null) {
      return;
    }
    try {
      if (container.read(sessionControllerProvider) != SessionStatus.signedIn) {
        return;
      }
      container.read(syncControllerProvider.notifier).run(trigger: trigger);
    } catch (_) {
      // Lifecycle triggers never throw into the framework.
    }
  }
}

/// Observes foreground resume and triggers a sync run.
class SyncForegroundObserver extends WidgetsBindingObserver {
  SyncForegroundObserver();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SyncLifecycle.on(SyncRunTrigger.foreground);
    }
  }
}
