import 'package:flutter/material.dart';
import 'package:test_p1/design_system/tokens.dart';

/// A shared widget that provides standardized page padding.
///
/// Lays out content as:
///   Align(top-center)
///     Padding(
///       padding: EdgeInsetsDirectional.only(
///         start: AppSpacing.pageHorizontal,
///         end: AppSpacing.pageHorizontal,
///       ),
///       child: child,
///     ),
///
/// Content spans the full width of the page minus the page horizontal padding on
/// every screen width, so card edges stay identical to the Reports screen from
/// 360 dp out to wide windows.
///
/// Use [fullBleed: true] for elements that should span edge-to-edge (e.g. charts,
/// horizontal carousels). When fullBleed is true, the Padding is omitted and the
/// child is placed directly.
class AppPageBody extends StatelessWidget {
  const AppPageBody({
    super.key,
    required this.child,
    this.fullBleed = false,
  });

  final Widget child;
  /// When true, the content spans the full width of the screen (no horizontal
  /// padding). Use for charts, carousels, or any element that needs
  /// edge-to-edge layout.
  final bool fullBleed;

  @override
  Widget build(BuildContext context) {
    if (fullBleed) {
      return child;
    }

    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: AppSpacing.pageHorizontal,
          end: AppSpacing.pageHorizontal,
        ),
        child: child,
      ),
    );
  }
}