import 'package:flutter/material.dart';

import '../tokens.dart';

/// A single-line or multi-line text input. Radius 12, focus ring in
/// the theme primary color.
///
/// The error state uses coral and an inline message; it never blocks
/// typing and never uses a harsh red.
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helperText,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.enabled = true,
    this.focusNode,
    this.obscureText = false,
    this.suffix,
    this.autofocus = false,
  });

  /// Already-localized strings.
  final String label;
  final String? hint;
  final String? helperText;
  final String? errorText;

  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final bool enabled;
  final FocusNode? focusNode;

  /// Hides the characters (passwords).
  final bool obscureText;

  /// Optional trailing widget (e.g. the reveal toggle), sized by caller.
  final Widget? suffix;
  final bool autofocus;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late final FocusNode _focusNode = widget.focusNode ?? FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChanged);
    if (widget.focusNode == null) _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final bool hasError = (widget.errorText ?? '').isNotEmpty;
    return AnimatedBuilder(
      animation: _focusNode,
      builder: (BuildContext context, Widget? child) {
        final AppThemeTokens tokens = context.tokens;
        final bool focused = _focusNode.hasFocus;
        final Color borderColor = hasError
            ? tokens.error
            : focused
            ? tokens.primary
            : tokens.outline;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AnimatedContainer(
              duration: AppMotion.durationOf(context),
              // A 4 px soft ring around the field while it is focused,
              // matching the 2 px primary border.
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: focused && !hasError
                    ? tokens.primarySoft
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(
                  AppRadii.textField + AppSpacing.xs,
                ),
              ),
              child: TextField(
                controller: widget.controller,
                focusNode: _focusNode,
                enabled: widget.enabled,
                autofocus: widget.autofocus,
                onChanged: widget.onChanged,
                onSubmitted: widget.onSubmitted,
                keyboardType: widget.keyboardType,
                textInputAction: widget.textInputAction,
                obscureText: widget.obscureText,
                maxLines: widget.maxLines,
                style: AppTypeScale.body.copyWith(
                  color: widget.enabled ? tokens.text : tokens.disabled,
                ),
                cursorColor: tokens.primary,
                decoration: InputDecoration(
                  labelText: widget.label,
                  hintText: widget.hint,
                  helperText: widget.helperText,
                  suffixIcon: widget.suffix,
                  errorText: widget.errorText,
                  filled: true,
                  fillColor: widget.enabled
                      ? tokens.surfaceSunken
                      : tokens.surfaceSunken.withValues(alpha: 0.5),
                  border: _border(borderColor, width: AppSizes.borderWidth),
                  enabledBorder: _border(
                    borderColor,
                    width: AppSizes.borderWidth,
                  ),
                  focusedBorder: _border(borderColor, width: 2),
                  errorBorder: _border(
                    tokens.error,
                    width: AppSizes.borderWidth,
                  ),
                  focusedErrorBorder: _border(tokens.error, width: 2),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  OutlineInputBorder _border(Color color, {required double width}) {
    return OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadii.textField)),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
