import 'package:flutter/material.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Placeholder for the Profile tab.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.profileTitle,
      body: EmptyState(
        icon: Icons.person_outline,
        title: context.l10n.profileEmptyTitle,
        message: context.l10n.profileEmptyBody,
      ),
    );
  }
}
