import 'package:flutter/material.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Placeholder for the Home tab. Its real content arrives in a later task;
/// for now it carries the frame, the title and an inviting empty state.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.homeTitle,
      body: EmptyState(
        icon: Icons.home_outlined,
        title: context.l10n.homeEmptyTitle,
        message: context.l10n.homeEmptyBody,
        // A live input and button are shown here only so the foundation
        // can be inspected on a real device. A later task replaces this
        // body with the real dashboard.
        action: AppTextField(
          label: context.l10n.fieldLabel,
          hint: context.l10n.fieldHint,
          helperText: context.l10n.fieldHelper,
          controller: _controller,
        ),
      ),
    );
  }
}
