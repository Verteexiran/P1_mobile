import 'package:flutter/material.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Reports tab placeholder: keeps the /reports route and tab position while
/// the old Report feature is removed. Shows only the existing localized title.
class ReportsTab extends StatelessWidget {
  const ReportsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final Color textColor = context.tokens.text;
    return AppScaffold(
      title: l10n.reportsTitle,
      body: Center(
        child: Text(
          l10n.reportsTitle,
          style: AppTypeScale.body.copyWith(color: textColor),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
