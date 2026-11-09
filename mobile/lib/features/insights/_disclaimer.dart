import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'insight_models.dart';

/// Subtle disclaimer at the bottom.
class _InsightDisclaimer extends StatelessWidget {
  const _InsightDisclaimer();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.surfaceSecondary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: tokens.outline,
          width: 0.5,
        ),
      ),
      child: Text(
        l.insightDisclaimer,
        style: AppTypeScale.caption.copyWith(
          color: tokens.textSubtle,
          height: 1.4,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}