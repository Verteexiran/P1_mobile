import 'package:flutter/material.dart';

import '../tokens.dart';

/// The three button weights. There is no fourth: color is never the only
/// signal, and each variant is also distinguished by its border and fill.
enum AppButtonVariant { primary, secondary, text }

/// The app's button. Minimum height 64, radius 16.
///
/// While [isLoading] is true the button ignores taps and shows a spinner,
/// so a slow action never looks frozen or gets triggered twice.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.expand = true,
    this.semanticLabel,
  });

  /// Already-localized text. No UI string is hard-coded in this widget.
  final String label;

  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;

  /// Whether the button stretches to the full width of its parent.
  final bool expand;

  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    final bool enabled = onPressed != null && !isLoading;
    final Color foreground = switch (variant) {
      AppButtonVariant.primary => tokens.background,
      AppButtonVariant.secondary => tokens.primary,
      AppButtonVariant.text => tokens.primary,
    };

    final TextStyle labelStyle = AppTypeScale.bodyMedium.copyWith(
      color: enabled ? foreground : tokens.disabled,
    );

    final Widget content = AnimatedSwitcher(
      duration: AppMotion.durationOf(context),
      child: isLoading
          ? Row(
              key: const ValueKey<String>('loading'),
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foreground,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: labelStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            )
          : Row(
              key: const ValueKey<String>('idle'),
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 22, color: foreground),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: labelStyle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
    );

    // An expanding button fills the incoming width (a Column's stretch
    // or an Expanded flex) without ever asking for an unbounded width
    // itself — so it stays legal inside Rows, dialogs, and scroll views.
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.buttonMinHeight),
        child: Material(
          color: _background(context, enabled),
          borderRadius: BorderRadius.circular(AppRadii.button),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            splashColor: _splashColor(context),
            highlightColor: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.button),
                border: Border.all(
                  color: _borderColor(context, enabled),
                  width: AppSizes.borderWidth,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.lg,
                ),
                child: DefaultTextStyle.merge(
                  style: labelStyle,
                  textAlign: TextAlign.center,
                  child: IconTheme.merge(
                    data: IconThemeData(color: foreground, size: 22),
                    child: SizedBox(
                      width: expand ? double.infinity : null,
                      child: Center(child: content),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _background(BuildContext context, bool enabled) {
    if (!enabled) return Colors.transparent;
    final AppThemeTokens tokens = context.tokens;
    return switch (variant) {
      AppButtonVariant.primary => tokens.primary,
      AppButtonVariant.secondary => tokens.surfaceElevated,
      AppButtonVariant.text => Colors.transparent,
    };
  }

  Color _borderColor(BuildContext context, bool enabled) {
    final AppThemeTokens tokens = context.tokens;
    if (!enabled) return tokens.outline;
    return switch (variant) {
      AppButtonVariant.primary => tokens.primary,
      AppButtonVariant.secondary => tokens.outlineStrong,
      AppButtonVariant.text => Colors.transparent,
    };
  }

  Color? _splashColor(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    return switch (variant) {
      AppButtonVariant.primary => tokens.primaryPressed,
      AppButtonVariant.secondary => tokens.primarySoft,
      AppButtonVariant.text => tokens.primarySoft,
    };
  }
}
