/// F09: small day picker button used by the new-report sheet.
library;

import 'package:flutter/material.dart';

import 'package:test_p1/design_system/tokens.dart';

class ReportDayButton extends StatelessWidget {
  const ReportDayButton({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadii.textField),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: context.tokens.surfaceSunken,
          borderRadius: BorderRadius.circular(AppRadii.textField),
          border: Border.all(color: context.tokens.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: AppTypeScale.caption.copyWith(
                color: context.tokens.textMuted,
              ),
            ),
            Text(
              value,
              style: AppTypeScale.smallMedium.copyWith(
                color: context.tokens.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
