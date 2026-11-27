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

/// Account creation: email OR phone plus a password (POST /auth/signup).
///
/// Exactly one identifier travels per request - the mode switch makes the
/// contract's XOR rule visible instead of guessed. Local errors are inline
/// and Farsi and never block typing; a 409/429 arrives through
/// [signUpProvider] with its own wording in the error box.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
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
        .read(signUpProvider.notifier)
        .submit(
          identifier: _identifier.text,
          isEmail: _isEmail,
          password: _password.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final SignUpState state = ref.watch(signUpProvider);
    // Success hands the identifier to the OTP controller and moves on;
    // the route itself is gated by the session router.
    ref.listen<SignUpState>(signUpProvider, (
      SignUpState? prev,
      SignUpState next,
    ) {
      if (next.succeeded && !(prev?.succeeded ?? false)) {
        context.go(AppRoutes.authVerify);
      }
    });
    return AppScaffold(
      title: l10n.authSignUpTitle,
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
            Text(l10n.authSignUpSubtitle, style: AppTypeScale.small),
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
              label: l10n.authContinue,
              isLoading: state.pending,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(l10n.authHaveAccount, style: AppTypeScale.small),
                const SizedBox(width: AppSpacing.xs),
                AppButton(
                  label: l10n.authLoginButton,
                  variant: AppButtonVariant.text,
                  expand: false,
                  onPressed: () => context.go(AppRoutes.authLogin),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}
