import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/profile/change_password_controller.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The change-password form (`POST /auth/password/change`): current
/// password, new password, confirmation. The server revokes every
/// other session; a 401 means the current password is wrong and gets
/// its own Farsi wording instead of a generic session message.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  /// Local check: the typed confirmation must repeat the new password.
  bool _mismatch = false;

  @override
  void initState() {
    super.initState();
    // A previous attempt's outcome must not greet a fresh form. Deferred
    // past the first build: Riverpod forbids modifying a provider while
    // the widget tree is still mounting (initState/build).
    Future(() {
      if (mounted) ref.read(changePasswordProvider.notifier).reset();
    });
  }

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String newPassword = _newCtrl.text;
    if (newPassword != _confirmCtrl.text) {
      setState(() => _mismatch = true);
      return;
    }
    setState(() => _mismatch = false);
    final bool ok = await ref
        .read(changePasswordProvider.notifier)
        .submit(currentPassword: _currentCtrl.text, newPassword: newPassword);
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ChangePasswordState status = ref.watch(changePasswordProvider);

    return AppScaffold(
      title: l10n.authChangePasswordTitle,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // The server refused: a wrong current password gets its own
            // sentence; anything else maps through the error envelope.
            if (status.failure != null) ...<Widget>[
              FriendlyError(
                title: l10n.errorTitle,
                message: status.wrongCurrent
                    ? l10n.authErrorWrongCurrent
                    : status.failure!.message(l10n),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            // The typed confirmation differs from the new password.
            if (_mismatch) ...<Widget>[
              FriendlyError(
                title: l10n.errorTitle,
                message: l10n.authErrorPasswordMismatch,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppTextField(
                    controller: _currentCtrl,
                    label: l10n.authCurrentPassword,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _newCtrl,
                    label: l10n.authNewPassword,
                    helperText: l10n.authPasswordHelper,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _confirmCtrl,
                    label: l10n.authConfirmPassword,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: <Widget>[
                AppButton(
                  label: l10n.authCancel,
                  variant: AppButtonVariant.secondary,
                  expand: false,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const Spacer(),
                Expanded(
                  child: AppButton(
                    label: l10n.authChangePasswordButton,
                    isLoading: status.pending,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
