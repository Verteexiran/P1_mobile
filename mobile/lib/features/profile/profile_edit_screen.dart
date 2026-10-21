import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/profile/profile_controller.dart';
import 'package:test_p1/features/profile/profile_validators.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The profile edit form: the contract's editable fields (name, age,
/// gender, height + unit, weight + unit) laid out directly on one
/// screen, in Farsi with Persian digits. Saving runs a diff through
/// [ProfileController.save] and reports the fresh profile back through
/// [ProfileEditScreen.onSaved].
class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({
    super.key,
    required this.profile,
    required this.onSaved,
  });

  /// The values the form starts from.
  final ProfileDto profile;

  /// Called after a successful save, with the profile the server
  /// returned.
  final ValueChanged<ProfileDto> onSaved;

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  String _gender = 'female';
  String _heightUnit = 'cm';
  String _weightUnit = 'kg';

  /// Client-side validation error of the last save attempt, if any.
  ProfileValidationError? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.profile.name ?? '';
    _ageCtrl.text = _displayNumber(widget.profile.age);
    _heightCtrl.text = _displayNumber(widget.profile.height);
    _weightCtrl.text = _displayNumber(widget.profile.weight);
    // Existing users with a removed gender value keep the field empty so
    // they can pick a valid option again; the server value is untouched.
    _gender =
        widget.profile.gender != null &&
            !ProfileValidators.genders.contains(widget.profile.gender)
        ? ''
        : widget.profile.gender ?? '';
    _heightUnit = widget.profile.heightUnit ?? 'cm';
    _weightUnit = widget.profile.weightUnit ?? 'kg';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  /// Latin [value] as the Persian digits the screen shows; a whole
  /// double loses its `.0` (175.0 -> ۱۷۵, 72.5 -> ۷۲.۵).
  String _displayNumber(num? value) {
    if (value == null) return '';
    final String latin = value is int || value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toString();
    return PersianNumbers.toPersian(latin);
  }

  /// Validates every field against the contract's rules; null means
  /// the save may go ahead.
  ProfileValidationError? _validateForm() {
    return ProfileValidators.name(_nameCtrl.text) ??
        ProfileValidators.age(_ageCtrl.text) ??
        ProfileValidators.height(_heightCtrl.text, unit: _heightUnit) ??
        ProfileValidators.weight(_weightCtrl.text, unit: _weightUnit);
  }

  Future<void> _save() async {
    final ProfileValidationError? error = _validateForm();
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() => _error = null);
    final bool ok = await ref
        .read(profileControllerProvider.notifier)
        .save(
          name: _nameCtrl.text.trim().isEmpty ? null : _nameCtrl.text.trim(),
          age: ProfileValidators.parseAge(_ageCtrl.text),
          gender: _gender,
          height: ProfileValidators.parseMeasurement(_heightCtrl.text),
          heightUnit: _heightUnit,
          weight: ProfileValidators.parseMeasurement(_weightCtrl.text),
          weightUnit: _weightUnit,
        );
    if (!ok || !mounted) return;
    final ProfileDto? saved = ref.read(profileControllerProvider).profile;
    if (saved != null) widget.onSaved(saved);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final ProfileState status = ref.watch(profileControllerProvider);

    return AppScaffold(
      title: l10n.profileEditTitle,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            // Client-side validation error of the last save attempt.
            if (_error != null) ...<Widget>[
              FriendlyError(
                title: l10n.errorTitle,
                message: _error!.message(l10n),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            // API failure of the PATCH.
            if (status.failure != null) ...<Widget>[
              FriendlyError(
                title: l10n.errorTitle,
                message: status.failure!.message(l10n),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppTextField(
                    controller: _nameCtrl,
                    label: l10n.editName,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _ageCtrl,
                    label: l10n.editAge,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _sectionLabel(l10n.profileGender),
                  const SizedBox(height: AppSpacing.sm),
                  if (_gender.isEmpty)
                    Text(
                      l10n.onboardingGender,
                      style: AppTypeScale.small.copyWith(
                        color: context.tokens.textSubtle,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      for (final String g in ProfileValidators.genders)
                        _chip(
                          label: _genderLabel(l10n, g),
                          selected: _gender == g,
                          onTap: () => setState(() => _gender = g),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _heightCtrl,
                    label: l10n.profileHeight,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _sectionLabel(l10n.profileHeightUnit),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      for (final String u in ProfileValidators.heightUnits)
                        _chip(
                          label: u,
                          selected: _heightUnit == u,
                          onTap: () => setState(() => _heightUnit = u),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _weightCtrl,
                    label: l10n.profileWeight,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _save(),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _sectionLabel(l10n.profileWeightUnit),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      for (final String u in ProfileValidators.weightUnits)
                        _chip(
                          label: u,
                          selected: _weightUnit == u,
                          onTap: () => setState(() => _weightUnit = u),
                        ),
                    ],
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
                    label: l10n.authSave,
                    isLoading: status.status == ProfileStatus.saving,
                    onPressed: _save,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(text, style: AppTypeScale.bodyMedium);
  }

  /// One selectable chip, at least [AppSizes.minTapTarget] tall so it
  /// clears the tap-target rule. Selection shows a check icon as well
  /// as color (rules 9: color is never the only signal).
  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: selected
                ? context.tokens.primarySoft
                : context.tokens.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadii.chip),
            border: Border.all(
              color: selected ? context.tokens.primary : context.tokens.outline,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                label,
                style: AppTypeScale.bodyMedium.copyWith(
                  color: selected
                      ? context.tokens.primary
                      : context.tokens.textMuted,
                ),
              ),
              if (selected) ...<Widget>[
                const SizedBox(width: AppSpacing.xs),
                Icon(Icons.check, size: 18, color: context.tokens.primary),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _genderLabel(AppLocalizations l10n, String value) => switch (value) {
    'female' => l10n.genderFemale,
    'male' => l10n.genderMale,
    _ => value,
  };
}
