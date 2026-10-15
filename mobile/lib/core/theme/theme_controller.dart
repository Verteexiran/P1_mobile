import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/theme/theme_store.dart';

/// Holds `isDarkMode` for the whole app (true = dark, false = light).
///
/// Starts dark, then restores: stored preference wins, otherwise the OS
/// `platformBrightness`, so a fresh install follows
/// prefers-color-scheme until the user overrides it from Profile.
class ThemeController extends Notifier<bool> {
  @override
  bool build() {
    unawaited(_restore());
    return true;
  }

  Future<void> _restore() async {
    String? saved;
    try {
      saved = await ref.read(themeStoreProvider).read();
    } catch (_) {
      return;
    }
    if (!ref.mounted) return;
    // A toggle/set that landed while storage was read wins.
    if (state != true) return;
    if (saved == 'light') {
      state = false;
    } else if (saved == 'dark') {
      state = true;
    } else {
      final Brightness platform =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      state = platform != Brightness.light;
    }
  }

  /// Flips the theme and persists the choice.
  Future<void> toggleTheme() => setTheme(!state);

  /// Sets the theme explicitly and persists the choice.
  Future<void> setTheme(bool isDarkMode) async {
    state = isDarkMode;
    try {
      await ref.read(themeStoreProvider).save(isDarkMode ? 'dark' : 'light');
    } catch (_) {
      // Storage failure never blocks the visible toggle.
    }
  }

  /// Clears the override so the next launch follows the system again.
  Future<void> resetToSystem() async {
    try {
      await ref.read(themeStoreProvider).clear();
    } catch (_) {
      // Best effort only.
    }
    if (!ref.mounted) return;
    final Brightness platform =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    state = platform != Brightness.light;
  }
}

/// The theme switch. Read by `TestP1App`; written by the Profile toggle.
final NotifierProvider<ThemeController, bool> themeControllerProvider =
    NotifierProvider<ThemeController, bool>(ThemeController.new);
