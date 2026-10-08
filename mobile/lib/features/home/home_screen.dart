import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Home tab: entry points to the local records (F05). The real dashboard
/// arrives later; for now the empty state invites the first entry.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.homeTitle,
      body: EmptyState(
        icon: Icons.home_outlined,
        title: context.l10n.homeEmptyTitle,
        message: context.l10n.homeEmptyBody,
        action: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppButton(
              label: context.l10n.recordsAddNew,
              icon: Icons.add,
              onPressed: () => context.push(AppRoutes.recordsNew),
            ),
            const SizedBox(height: 8),
            AppButton(
              label: context.l10n.recordsViewAll,
              icon: Icons.list_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.push(AppRoutes.records),
            ),
          ],
        ),
      ),
    );
  }
}
