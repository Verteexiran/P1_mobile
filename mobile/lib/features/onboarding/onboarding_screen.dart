import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_progress_bar.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/onboarding/onboarding_controller.dart';
import 'package:test_p1/features/profile/profile_validators.dart';
import 'package:test_p1/l10n/l10n.dart';

/// A short, step-by-step welcome shown right after the first login. Only
/// the contract's profile fields are asked (docs/api/profile.md): name,
/// age, gender, height (+unit), weight (+unit). One question per step,
/// every step skippable, a progress bar for the answers collected so
/// far, and a single partial PATCH when the flow ends.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.controller, this.onCompleted});

  /// The flow to drive. Normally omitted: the screen reads the app-wide
  /// [onboardingProvider]. Tests may pass an explicit instance.
  final OnboardingController? controller;

  /// Called once the flow is complete (PATCH sent, or nothing to send).
  final VoidCallback? onCompleted;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  String _gender = '';
  String _heightUnit = 'cm';
  String _weightUnit = 'kg';

  OnboardingController get _controller =>
      widget.controller ?? ref.read(onboardingProvider.notifier);

  /// Answers collected so far, shown on the progress bar.
  int get completedCount => ref
      .read(onboardingProvider)
      .answers
      .values
      .where((String? v) => v != null)
      .length;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  /// Continue: validate and record the answer, then advance. Does
  /// nothing when the input is empty - skipping is the explicit path.
  void _moveNext() {
    final String? answer = _currentAnswer();
    if (answer == null || answer.isEmpty) return;
    if (!_controller.answerCurrent(answer)) return;
    _controller.next();
  }

  /// Done on the last step: record the answer, then end the flow with
  /// the partial PATCH. An empty last answer still ends the flow -
  /// every step is optional - it just sends nothing for that field.
  Future<void> _submitCurrent() async {
    final String? answer = _currentAnswer();
    final bool ok = answer == null || answer.isEmpty
        ? await _controller.finish()
        : await _controller.submitCurrent(answer);
    if (ok && _controller.isComplete) widget.onCompleted?.call();
  }

  /// The raw text of the current step's input (gender is picked from
  /// the chips), or null when the step index is out of range.
  String? _currentAnswer() {
    switch (ref.read(onboardingProvider).step) {
      case 0:
        return _nameCtrl.text;
      case 1:
        return _ageCtrl.text;
      case 2:
        return _gender;
      case 3:
        return _heightCtrl.text;
      case 4:
        return _weightCtrl.text;
      default:
        return null;
    }
  }

  void _skip() => _controller.skip();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    // Watched (not read) so the flow rebuilds whenever the step,
    // status, failure or validation error changes.
    final OnboardingState state = ref.watch(onboardingProvider);
    final int step = state.step;

    return AppScaffold(
      title: l10n.onboardingTitle,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(top: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SizedBox(height: AppSpacing.lg),
            // Progress card.
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.onboardingProgressTitle,
                    style: AppTypeScale.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppProgressBar(
                    value: completedCount.toDouble(),
                    total: OnboardingController.stepCount.toDouble(),
                    semanticLabel: l10n.progressLabel,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    l10n.onboardingProgressSteps(
                      step + 1,
                      OnboardingController.stepCount,
                    ),
                    style: AppTypeScale.small,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            // Question card.
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: _buildStep(step),
            ),
            const SizedBox(height: AppSpacing.lg),
            // Validation error of the current answer (no retry: just fix it).
            if (state.error != null) ...<Widget>[
              FriendlyError(
                title: l10n.errorTitle,
                message: state.error!.message(l10n),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            // API failure of the final PATCH (retry re-sends it).
            if (state.failure != null) ...<Widget>[
              FriendlyError(
                title: l10n.errorTitle,
                message: state.failure!.message(l10n),
                onRetry: _submitCurrent,
                retryLabel: l10n.errorRetry,
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            // Step controls.
            Row(
              children: <Widget>[
                if (step > 0)
                  AppButton(
                    label: l10n.authBack,
                    variant: AppButtonVariant.secondary,
                    expand: false,
                    onPressed: _controller.back,
                  ),
                const Spacer(),
                if (step < OnboardingController.stepCount - 1)
                  AppButton(
                    label: l10n.authSkip,
                    variant: AppButtonVariant.text,
                    expand: false,
                    onPressed: _skip,
                  )
                else
                  const SizedBox.shrink(),
                const SizedBox(width: AppSpacing.md),
                AppButton(
                  label: step == OnboardingController.stepCount - 1
                      ? l10n.authDone
                      : l10n.authContinue,
                  expand: false,
                  isLoading: state.status == OnboardingStatus.saving,
                  onPressed: step == OnboardingController.stepCount - 1
                      ? () => _submitCurrent()
                      : () => _moveNext(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  /// The question of [step]; the default arm keeps the switch total.
  Widget _buildStep(int step) {
    final AppLocalizations l10n = context.l10n;
    switch (step) {
      case 0:
        return _nameStep(l10n);
      case 1:
        return _ageStep(l10n);
      case 2:
        return _genderStep(l10n);
      case 3:
        return _unitStep(
          label: l10n.onboardingHeight,
          unitLabel: l10n.onboardingHeightUnit,
          units: ProfileValidators.heightUnits,
          currentUnit: _heightUnit,
          onUnitChanged: (String u) {
            setState(() => _heightUnit = u);
            _controller.setUnit(3, u);
          },
          valueCtrl: _heightCtrl,
        );
      case 4:
        return _unitStep(
          label: l10n.onboardingWeight,
          unitLabel: l10n.onboardingWeightUnit,
          units: ProfileValidators.weightUnits,
          currentUnit: _weightUnit,
          onUnitChanged: (String u) {
            setState(() => _weightUnit = u);
            _controller.setUnit(4, u);
          },
          valueCtrl: _weightCtrl,
          isLast: true,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _nameStep(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l10n.onboardingName, style: AppTypeScale.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _nameCtrl,
          label: l10n.onboardingNameField,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _moveNext(),
        ),
      ],
    );
  }

  Widget _ageStep(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l10n.onboardingAge, style: AppTypeScale.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _ageCtrl,
          label: l10n.onboardingAgeField,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _moveNext(),
        ),
      ],
    );
  }

  Widget _genderStep(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(l10n.onboardingGender, style: AppTypeScale.bodyMedium),
        const SizedBox(height: AppSpacing.md),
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
      ],
    );
  }

  Widget _unitStep({
    required String label,
    required String unitLabel,
    required List<String> units,
    required String currentUnit,
    required ValueChanged<String> onUnitChanged,
    required TextEditingController valueCtrl,
    bool isLast = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(label, style: AppTypeScale.bodyMedium),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.center,
          children: <Widget>[
            for (final String unit in units)
              _chip(
                label: unit,
                selected: unit == currentUnit,
                onTap: () => onUnitChanged(unit),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppTextField(
          controller: valueCtrl,
          label: unitLabel,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => isLast ? _submitCurrent() : _moveNext(),
        ),
      ],
    );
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
    'other' => l10n.genderOther,
    'prefer_not_to_say' => l10n.genderPreferNotToSay,
    _ => value,
  };
}
