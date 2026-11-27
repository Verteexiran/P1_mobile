import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/app_shell.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/features/ai/ai_screen.dart';
import 'package:test_p1/features/auth/login_screen.dart';
import 'package:test_p1/features/auth/otp_screen.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/auth/sign_up_screen.dart';
import 'package:test_p1/features/auth/welcome_screen.dart';
import 'package:test_p1/features/dev_gallery/gallery_screen.dart';
import 'package:test_p1/features/dev_server_check/server_check_screen.dart';
import 'package:test_p1/features/home/home_screen.dart';
import 'package:test_p1/features/onboarding/onboarding_screen.dart';
import 'package:test_p1/features/profile/profile_repository.dart';
import 'package:test_p1/features/profile/profile_screen.dart';
import 'package:test_p1/features/records/manual_entry_screen.dart';
import 'package:test_p1/features/records/records_list_screen.dart';
import 'package:test_p1/features/reports/presentation/reports_tab.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The insights screen widget.
/// Displays insights data with trend charts and metrics.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    return AppScaffold(
      body: Center(
        child: Text(
          context.l10n.insightsTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
      ),
    );
  }
}
import 
