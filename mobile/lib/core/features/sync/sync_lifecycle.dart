/// F06 triggers that start a sync run (compile-safe stub for F07 gates).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/features/sync/sync_controller.dart';
import 'package:test_p1/core/features/sync/sync_providers.dart';

/// One sync trigger. The controller gates on [SyncState.isRunning], so
/// parallel triggers are safe.
enum SyncRunTriggerX { open, signIn, foreground }

/// Starts runs through the controller. The session gate blocks runs while
/// signed out (wired by the app shell in the full F06 task).
class SyncLifecycle {
  const SyncLifecycle._();

  static void on(SyncRunTrigger trigger) {
    _scope?.read(syncControllerProvider.notifier).run(trigger: trigger);
  }

  static Ref? _scope;
  static void setScope(Ref ref) => _scope = ref;
}
