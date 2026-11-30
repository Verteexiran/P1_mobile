import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/auth/auth_form_widgets.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The signed-out landing screen: create an account, sign in, or use the
/// Google/Apple interface. Farsi, dark, RTL; the router keeps every
/// protected route away from this state.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppScaffold(
      showAppBar: false,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SizedBox(height: AppSpacing.section),
            Image.asset(
              'assets/branding/logo-foreground.png',
                color: context.tokens.primary,
                colorBlendMode: BlendMode.srcIn,
              width: 120,
              height: 120,
            ),
            const Text(
              AppConfig.appName,
              textAlign: TextAlign.center,
              style: AppTypeScale.h2,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.authWelcomeTitle,
              textAlign: TextAlign.center,
              style: AppTypeScale.h3,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.authWelcomeBody,
              textAlign: TextAlign.center,
              style: AppTypeScale.small,
            ),
            const SizedBox(height: AppSpacing.section),
            AppButton(
              label: l10n.authSignUpButton,
              onPressed: () => context.go(AppRoutes.authSignUp),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: l10n.authLoginButton,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go(AppRoutes.authLogin),
            ),
            const SocialSignInRow(),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}
