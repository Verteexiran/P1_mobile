import 'package:flutter/material.dart';

import '../tokens.dart';

/// The screen frame: theme background, safe areas, and an optional
/// bottom bar that clears the system navigation inset.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.title,
    this.leading,
    this.actions,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.showAppBar = true,
    this.padded = true,
  });

  final Widget body;

  /// Already-localized screen title. Omit for a screen without a bar.
  /// Optional leading widget (e.g. an explicit back button; GoRouter
  /// routes opened with go do not always offer a system back).
  final Widget? leading;

  final String? title;
  final List<Widget>? actions;
  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;
  final bool showAppBar;

  /// Whether [body] gets the standard horizontal page padding.
  final bool padded;

  @override
  Widget build(BuildContext context) {
    final bool hasTitle = title != null && title!.isNotEmpty;
    return Scaffold(
      backgroundColor: context.tokens.background,
      appBar: showAppBar && hasTitle
          ? AppBar(
              leading: leading,
              title: Text(title!),
              actions: actions,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(AppSizes.borderWidth),
                child: Container(
                  height: AppSizes.borderWidth,
                  color: context.tokens.outline,
                ),
              ),
            )
          : null,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,
      body: SafeArea(
        top: showAppBar && hasTitle ? false : true,
        bottom: true,
        child: padded
            ? Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageHorizontal,
                ),
                child: body,
              )
            : body,
      ),
    );
  }
}
