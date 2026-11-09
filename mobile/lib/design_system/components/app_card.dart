import 'package:flutter/material.dart';

import '../tokens.dart';

/// A content panel: white surface, subtle warm border, 18-24dp radius,
/// consistent internal padding, minimal shadow (this app uses elevation
/// expressed by a lighter surface plus a hairline rather than a drop shadow).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.onLongPress,
    this.color,
    this.borderColor,
    this.margin,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(AppRadii.card);
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color ?? context.tokens.surface,
          borderRadius: radius,
          border: Border.all(
            color: borderColor ?? context.tokens.outlineStrong,
            width: AppSizes.borderWidth,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0x14172923),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: radius,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}
