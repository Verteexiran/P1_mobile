import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/auth/auth_controller.dart';
import 'package:test_p1/features/auth/social_auth_provider.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Two-segment switch choosing how the user is identified: email or phone.
///
/// This makes the contract's XOR rule structural - exactly one identifier
/// kind travels per request. The selected segment is marked by fill,
/// border *and* a check icon, never colour alone (rules 9), and every
/// segment is 56 px tall (minimum tap target).
class IdentifierModeSwitch extends StatelessWidget {
  const IdentifierModeSwitch({
    super.key,
    required this.isEmail,
    required this.onChanged,
  });

  final bool isEmail;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: context.tokens.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        border: Border.all(
          color: context.tokens.outline,
          width: AppSizes.borderWidth,
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _ModeSegment(
              label: l10n.authModeEmail,
              icon: Icons.mail_outline,
              selected: isEmail,
              onTap: () => onChanged(true),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _ModeSegment(
              label: l10n.authModePhone,
              icon: Icons.smartphone,
              selected: !isEmail,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  const _ModeSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
        child: Material(
          color: selected
              ? context.tokens.primarySoft
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.chip - 2),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                if (selected) ...<Widget>[
                  Icon(Icons.check, size: 18, color: context.tokens.primary),
                  const SizedBox(width: AppSpacing.xs),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypeScale.smallMedium.copyWith(
                      color: selected
                          ? context.tokens.primary
                          : context.tokens.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Password input with a reveal toggle and the contract's helper text
/// (8-128 characters). The toggle is a 56 px target with a Farsi tooltip.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String? label;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction? textInputAction;
  final bool autofocus;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    return AppTextField(
      controller: widget.controller,
      label: widget.label ?? l10n.authPasswordField,
      helperText: l10n.authPasswordHelper,
      errorText: widget.errorText,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      textInputAction: widget.textInputAction,
      autofocus: widget.autofocus,
      obscureText: _obscured,
      keyboardType: TextInputType.visiblePassword,
      suffix: IconButton(
        icon: Icon(
          _obscured ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 22,
          color: context.tokens.textMuted,
        ),
        tooltip: _obscured ? l10n.authShowPassword : l10n.authHidePassword,
        constraints: const BoxConstraints(
          minWidth: AppSizes.minTapTarget,
          minHeight: AppSizes.minTapTarget,
        ),
        onPressed: () => setState(() => _obscured = !_obscured),
      ),
    );
  }
}

/// The Google and Apple buttons plus the calm "not configured" notice.
///
/// The buttons are always visible and always go through the
/// [SocialAuthProvider] interface; the real SDKs arrive in a later task
/// (Apple needs the iOS developer setup on the Mac). Until then the
/// interface answers "unavailable" and the row shows a quiet Farsi note -
/// never a crash, never an error tone.
class SocialSignInRow extends ConsumerWidget {
  const SocialSignInRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final SocialState state = ref.watch(socialSignInProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: AppSpacing.xl),
        Center(child: Text(l10n.authOrContinueWith, style: AppTypeScale.small)),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: <Widget>[
            Expanded(
              child: AppButton(
                label: l10n.authGoogle,
                icon: Icons.g_mobiledata,
                variant: AppButtonVariant.secondary,
                isLoading: state.pending,
                onPressed: () => ref
                    .read(socialSignInProvider.notifier)
                    .signIn(SocialProviderKind.google),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AppButton(
                label: l10n.authApple,
                icon: Icons.apple,
                variant: AppButtonVariant.secondary,
                isLoading: state.pending,
                onPressed: () => ref
                    .read(socialSignInProvider.notifier)
                    .signIn(SocialProviderKind.apple),
              ),
            ),
          ],
        ),
        if (state.failure != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          _SocialNotice(message: state.failure!.message(l10n)),
        ],
      ],
    );
  }
}

/// A quiet information line - muted text and an info icon, deliberately
/// not the coral error treatment, because "not configured" is not a
/// failure the user caused.
class _SocialNotice extends StatelessWidget {
  const _SocialNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      key: const ValueKey<String>('social-notice'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.info_outline,
          size: 20,
          color: context.tokens.textSubtle,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            message,
            style: AppTypeScale.small.copyWith(
              color: context.tokens.textSubtle,
            ),
          ),
        ),
      ],
    );
  }
}
