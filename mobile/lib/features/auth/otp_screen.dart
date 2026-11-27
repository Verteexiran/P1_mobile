import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/auth/auth_controller.dart';
import 'package:test_p1/features/auth/auth_validators.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Six-digit code entry with a visible 60-second resend cooldown.
///
/// The cooldown counter runs locally and mirrors the backend's 60 s rule;
/// the resend button is disabled (and says why) until it reaches zero.
/// Wrong/expired codes and 429 answers arrive through [otpProvider] with
/// their own Farsi wording. On success the session gate opens and the
/// router navigates to Home by itself.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final TextEditingController _code = TextEditingController();
  AuthValidationError? _codeError;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _submit() {
    final AuthValidationError? error = AuthValidators.code(_code.text);
    setState(() => _codeError = error);
    if (error != null) return;
    ref.read(otpProvider.notifier).verify(_code.text);
  }

  Future<void> _resend() async {
    final bool sent = await ref.read(otpProvider.notifier).resend();
    if (sent && mounted) {
      _code.clear();
      if (_codeError != null) setState(() => _codeError = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final OtpState state = ref.watch(otpProvider);
    if (!state.ready) {
      // Reached without a pending signup (deep link or stale state):
      // show a calm way back instead of a broken form.
      return AppScaffold(
        title: l10n.authOtpTitle,
        body: EmptyState(
          icon: Icons.pin_outlined,
          title: l10n.authOtpTitle,
          message: l10n.authErrorNotFound,
          action: AppButton(
            label: l10n.authSignUpButton,
            onPressed: () => context.go(AppRoutes.authSignUp),
          ),
        ),
      );
    }
    return AppScaffold(
      title: l10n.authOtpTitle,
      leading: IconButton(
        icon: const Icon(Icons.arrow_forward),
        tooltip: l10n.authBack,
        constraints: const BoxConstraints(
          minWidth: AppSizes.minTapTarget,
          minHeight: AppSizes.minTapTarget,
        ),
        onPressed: () => context.go(AppRoutes.authSignUp),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SizedBox(height: AppSpacing.lg),
            Text(
              state.isEmail
                  ? l10n.authOtpSentEmail(state.target)
                  : l10n.authOtpSentPhone(state.target),
              style: AppTypeScale.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.authOtpValidFor, style: AppTypeScale.small),
            const SizedBox(height: AppSpacing.xl),
            AppTextField(
              controller: _code,
              label: l10n.authOtpField,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofocus: true,
              errorText: _codeError?.message(l10n),
              onChanged: (String _) {
                if (_codeError != null) setState(() => _codeError = null);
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
              label: l10n.authVerifyButton,
              isLoading: state.pending,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: state.cooldownSeconds > 0
                  ? l10n.authResendCooldown(
                      PersianNumbers.digits(state.cooldownSeconds),
                    )
                  : l10n.authResend,
              variant: AppButtonVariant.secondary,
              onPressed: state.canResend ? _resend : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: l10n.authOtpEditInfo,
              variant: AppButtonVariant.text,
              onPressed: () => context.go(AppRoutes.authSignUp),
            ),
          ],
        ),
      ),
    );
  }
}
