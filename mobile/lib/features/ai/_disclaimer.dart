import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'insight_models.dart';

/// Fixed disclaimer note under the chat.
class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tokens = context.tokens;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(
          start: 24,
          end: 24,
          bottom: 16,
        ),
        child: Text(
          l.aiDisclaimer,
          textAlign: TextAlign.center,
          style: AppTypeScale.caption.copyWith(
            color: tokens.textSubtle,
          ),
        ),
      ),
    );
  }
}