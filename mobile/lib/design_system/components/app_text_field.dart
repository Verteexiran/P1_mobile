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
    this.suffixIcon,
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

  /// Optional trailing widget (e.g. the reveal password toggle), sized by caller.
  final Widget? suffixIcon;

  /// Optional trailing widget (e.g. label suffix), sized by caller.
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
    final AppThemeTokens tokens = context.tokens;
    final bool hasError = (widget.errorText ?? '').isNotEmpty;
    final bool focused = _focusNode.hasFocus;

    // Border color based on state
    final Color borderColorDefault = tokens.outlineStrong;
    final Color borderColorFocus = tokens.primary;
    final Color borderColorError = tokens.error;

    // Fill color depends on enabled/focused/error state
    final Color fillColor = widget.enabled
        ? (focused && !hasError
            ? tokens.primarySoft
            : tokens.surface)
        : tokens.surface.withValues(alpha: 0.8);

    // Text color based on state
    final Color textColor = widget.enabled ? tokens.text : tokens.disabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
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
            color: textColor,
          ),
          cursorColor: tokens.primary,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            helperText: widget.helperText,
            errorText: widget.errorText,
            suffixIcon: widget.suffixIcon,
            suffix: widget.suffix,
            filled: true,
            fillColor: fillColor,
            border: _border(borderColorDefault, width: AppSizes.borderWidth),
            enabledBorder: _border(borderColorDefault, width: AppSizes.borderWidth),
            focusedBorder: _border(borderColorFocus, width: 2),
            errorBorder: _border(borderColorError, width: AppSizes.borderWidth),
            focusedErrorBorder: _border(borderColorError, width: 2),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
          ),
        ),
      ],
    );
  }

  OutlineInputBorder _border(Color color, {required double width}) {
    return OutlineInputBorder(
      borderRadius: const BorderRadius.all(Radius.circular(AppRadii.textField)),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
