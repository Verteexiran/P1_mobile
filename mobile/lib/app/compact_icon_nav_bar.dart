import 'package:flutter/material.dart';

/// Size constants for the compact icon-only floating pill bottom bar.
///
/// All values are in logical pixels (dp). The pill width is computed from
/// the tab count at build time so it never drifts out of sync with the tabs.
class CompactIconNavBarSizes {
  const CompactIconNavBarSizes._();

  /// Width of a single tab slot (the tap target).
  static const double slotWidth = 56;

  /// Height of a single tab slot and of the pill container.
  static const double slotHeight = 60;
  static const double pillHeight = 60;

  /// Horizontal padding inside the pill (each side).
  static const double containerHPadding = 6;

  /// Vertical padding inside the pill (each side). Appears as the gap around
  /// the selected indicator.
  static const double containerVPadding = 6;

  /// Selected indicator width / height (stadium).
  static const double indicatorWidth = 52;
  static const double indicatorHeight = 48;

  /// Icon size.
  static const double iconSize = 24;

  /// Bottom margin so the pill floats above the system navigation area.
  static const double bottomMargin = 12;

  /// Fully rounded (stadium) radius.
  static const double pillRadius = 999;
  static const double indicatorRadius = 24;

  /// Indicator fade/scale animation duration.
  static const Duration indicatorDuration = Duration(milliseconds: 200);

  /// Radius of a tab slot.
  static const double slotRadius = 28;

  /// Total pill width = tabCount * slotWidth + 2 * containerHPadding.
  static double pillWidth(int tabCount) =>
      tabCount * slotWidth + 2 * containerHPadding;
}

/// One destination of the compact bottom bar.
///
/// Kept free of navigation and business logic: the shell owns the index and
/// the onTap handler.
class CompactIconNavBarItem {
  const CompactIconNavBarItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.badge,
  });

  /// Icon shown when this tab is unselected.
  final IconData icon;

  /// Icon shown when this tab is selected (filled variant), if any.
  final IconData? selectedIcon;

  /// Localized accessibility label / tooltip. Kept from the existing keys.
  final String label;

  /// Optional badge / notification dot, positioned at the icon corner.
  final Widget? badge;
}

/// Compact icon-only bottom navigation pill.
///
/// Stateless, pure presentation. Renders one slot per item, each a
/// [slotWidth] x [slotHeight] hit area with no visible text label. The
/// selected slot shows an animated stadium indicator behind its icon.
///
/// Layout is Directionality-aware: in RTL the first tab appears on the right.
class CompactIconNavBar extends StatelessWidget {
  const CompactIconNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onTap,
  });

  final List<CompactIconNavBarItem> items;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextDirection direction =
        Directionality.maybeOf(context) ?? TextDirection.ltr;
    final int tabCount = items.length;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: CompactIconNavBarSizes.bottomMargin),
      child: Align(
        alignment: AlignmentDirectional.center,
        heightFactor: 1.0,
        child: Container(
          width: CompactIconNavBarSizes.pillWidth(tabCount),
          height: CompactIconNavBarSizes.pillHeight,
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius:
                BorderRadius.circular(CompactIconNavBarSizes.pillRadius),
            border: Border.all(color: scheme.outlineVariant, width: 1),
          ),
          child: Row(
            textDirection: direction,
            mainAxisSize: MainAxisSize.min,
            children: List.generate(tabCount, (index) {
              final item = items[index];
              return _NavSlot(
                key: ValueKey<String>('nav-$index'),
                item: item,
                selected: index == selectedIndex,
                onTap: () => onTap(index),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    super.key,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final CompactIconNavBarItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextDirection direction = Directionality.of(context);
    final bool rtl = direction == TextDirection.rtl;
    final IconData effectiveIcon = selected && item.selectedIcon != null
        ? item.selectedIcon!
        : item.icon;
    final Color iconColor = selected
        ? scheme.onSecondaryContainer
        : scheme.onSurfaceVariant;

    return SizedBox(
      width: CompactIconNavBarSizes.slotWidth,
      height: CompactIconNavBarSizes.slotHeight,
      child: Semantics(
        label: item.label,
        selected: selected,
        button: true,
        child: Tooltip(
          message: item.label,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(
                CompactIconNavBarSizes.slotRadius,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  if (selected)
                    AnimatedContainer(
                      duration: CompactIconNavBarSizes.indicatorDuration,
                      curve: Curves.easeInOut,
                      width: selected
                          ? CompactIconNavBarSizes.indicatorWidth
                          : 0,
                      height: selected
                          ? CompactIconNavBarSizes.indicatorHeight
                          : 0,
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(
                          CompactIconNavBarSizes.indicatorRadius,
                        ),
                      ),
                    ),
                  Icon(
                    effectiveIcon,
                    size: CompactIconNavBarSizes.iconSize,
                    color: iconColor,
                  ),
                  if (item.badge != null)
                    PositionedDirectional(
                      top: 0,
                      start: rtl ? 0 : null,
                      end: rtl ? null : 0,
                      child: item.badge!,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
