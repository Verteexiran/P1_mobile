import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/onboarding/onboarding_controller.dart';
import 'package:test_p1/l10n/l10n.dart';

/// Onboarding screen shown after first login.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.controller, this.onCompleted});

  final OnboardingController? controller;
  final VoidCallback? onCompleted;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: Center(child: Text('Onboarding')),
    );
  }
}