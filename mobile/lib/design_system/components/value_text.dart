import 'package:flutter/material.dart';

import '../tokens.dart';

/// A [Text] that always lays out left-to-right, for emails, phone numbers
/// and units.
class LtrText extends StatelessWidget {
  const LtrText(
    this.text, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: style,
      textDirection: TextDirection.ltr,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

/// A value followed by its unit, number first then unit.
class ValueWithUnit extends StatelessWidget {
  const ValueWithUnit({
    super.key,
    required this.value,
    this.unit = '',
    this.valueStyle,
    this.unitStyle,
  });

  final String value;
  final String unit;
  final TextStyle? valueStyle;
  final TextStyle? unitStyle;

  @override
  Widget build(BuildContext context) {
    final AppThemeTokens tokens = context.tokens;
    return Row(
      key: key,
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.rtl,
      children: <Widget>[
        Text(
          value,
          style: valueStyle ?? AppTypeScale.number.copyWith(color: tokens.text),
        ),
        if (unit.isNotEmpty) ...<Widget>[
          const SizedBox(width: AppSpacing.xs),
          LtrText(
            unit,
            style: unitStyle ?? AppTypeScale.unit.copyWith(color: tokens.textMuted),
          ),
        ],
      ],
    );
  }
}