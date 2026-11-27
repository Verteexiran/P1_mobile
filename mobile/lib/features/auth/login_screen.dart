import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/auth/auth_controller.dart';
import 'package:test_p1/features/auth/auth_form_widgets.dart';
import 'package:test_p1/features/auth/auth_validators.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Email-or-phone + password sign-in (POST /auth/login).
///
/// Field errors are local, inline and Farsi; they never block typing and
/// clear as soon as the user edits the field. Server failures (401/429)
/// arrive through [loginProvider] and render in the friendly error box
/// with their own wording.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final TextEditingController _identifier = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _isEmail = true;
  AuthValidationError? _identifierError;
  AuthValidationError? _passwordError;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final AuthValidationError? idError = AuthValidators.identifier(
      _identifier.text,
      isEmail: _isEmail,
    );
    final AuthValidationError? pwError = AuthValidators.password(
      _password.text,
    );
    setState(() {
      _identifierError = idError;
      _passwordError = pwError;
    });
    if (idError != null || pwError != null) return;
    ref
        .read(loginProvider.notifier)
        .submit(
          identifier: _identifier.text,
          isEmail: _isEmail,
          password: _password.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final LoginState state = ref.watch(loginProvider);
    return AppScaffold(
      title: l10n.authLoginTitle,
      leading: IconButton(
        icon: const Icon(Icons.arrow_forward),
        tooltip: l10n.authBack,
        constraints: const BoxConstraints(
          minWidth: AppSizes.minTapTarget,
          minHeight: AppSizes.minTapTarget,
        ),
        onPressed: () => context.go(AppRoutes.authWelcome),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.authLoginSubtitle, style: AppTypeScale.small),
            const SizedBox(height: AppSpacing.xl),
            IdentifierModeSwitch(
              isEmail: _isEmail,
              onChanged: (bool value) => setState(() {
                _isEmail = value;
                _identifierError = null;
              }),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              controller: _identifier,
              label: _isEmail ? l10n.authEmailField : l10n.authPhoneField,
              keyboardType: _isEmail
                  ? TextInputType.emailAddress
                  : TextInputType.phone,
              textInputAction: TextInputAction.next,
              errorText: _identifierError?.message(l10n),
              onChanged: (String _) {
                if (_identifierError != null) {
                  setState(() => _identifierError = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            PasswordField(
              controller: _password,
              errorText: _passwordError?.message(l10n),
              textInputAction: TextInputAction.done,
              onChanged: (String _) {
                if (_passwordError != null) {
                  setState(() => _passwordError = null);
                }
              },
              onSubmitted: (_) => _submit(),
            ),
            if (state.failure != null) ...<Widget>[
              const SizedBox(height: AppSpacing.lg),
              FriendlyError(
                title: l10n.errorTitle,
                message: state.failure!.message(l10n),
                onRetry: _submit,
                retryLabel: l10n.errorRetry,
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: l10n.authLoginButton,
              isLoading: state.pending,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(l10n.authNoAccount, style: AppTypeScale.small),
                const SizedBox(width: AppSpacing.xs),
                AppButton(
                  label: l10n.authSignUpButton,
                  variant: AppButtonVariant.text,
                  expand: false,
                  onPressed: () => context.go(AppRoutes.authSignUp),
                ),
              ],
            ),
            const SocialSignInRow(),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}
