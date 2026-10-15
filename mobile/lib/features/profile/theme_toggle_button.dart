import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/theme/theme_controller.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Sun/moon switch on the Profile tab (top-left in RTL via `actions`).
///
/// 56 px tap target per the Skylearn rule; the icon tracks the *current*
/// mode (moon in dark, sun in light) and the tooltip is Farsi.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isDarkMode = ref.watch(themeControllerProvider);
    return Semantics(
      toggled: isDarkMode,
      label: context.l10n.themeToggleTooltip,
      child: IconButton(
        key: const ValueKey<String>('theme-toggle'),
        icon: Icon(
          isDarkMode ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
        ),
        tooltip: context.l10n.themeToggleTooltip,
        color: context.tokens.primary,
        style: IconButton.styleFrom(
          minimumSize: const Size.square(AppSizes.minTapTarget),
        ),
        onPressed: () =>
            ref.read(themeControllerProvider.notifier).toggleTheme(),
      ),
    );
  }
}
