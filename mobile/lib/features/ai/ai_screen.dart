import 'package:flutter/material.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Placeholder for the AI tab.
class AiScreen extends StatelessWidget {
  const AiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.aiTitle,
      body: EmptyState(
        icon: Icons.auto_awesome_outlined,
        title: context.l10n.aiEmptyTitle,
        message: context.l10n.aiEmptyBody,
      ),
    );
  }
}
