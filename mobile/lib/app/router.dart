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
import 'package:test_p1/features/insights/insights_screen.dart';
import 'package:test_p1/features/onboarding/onboarding_screen.dart';
import 'package:test_p1/features/profile/profile_repository.dart';
import 'package:test_p1/features/profile/profile_screen.dart';
import 'package:test_p1/features/records/manual_entry_screen.dart';
import 'package:test_p1/features/records/records_list_screen.dart';
import 'package:test_p1/features/reports/report_detail_screen.dart';
import 'package:test_p1/features/reports/reports_screen.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The app router.
///
/// Five tabs live in a [StatefulShellRoute] so each tab keeps its own
/// navigation stack. The debug gallery sits outside the shell and is only
/// added when [includeDevRoutes] is true, which is [kDebugMode] in the
/// running app: a release build has no '/dev/gallery' route at all.
///
/// The auth routes are declared at the top level so they are reachable even
/// when the session gate has not yet confirmed the user's identity.
GoRouter createRouter({
  required bool includeDevRoutes,
  String initialLocation = AppRoutes.authWelcome,
  required SessionStatus Function() sessionStatus,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    debugLogDiagnostics: false,
    errorBuilder: (BuildContext context, GoRouterState state) =>
        const _RouteNotFoundScreen(),
    routes: <RouteBase>[
      // ---- Auth routes (only reachable while signed out) ----
      GoRoute(
        path: AppRoutes.authWelcome,
        builder: (BuildContext context, GoRouterState state) =>
            const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.authSignUp,
        builder: (BuildContext context, GoRouterState state) =>
            const SignUpScreen(),
      ),
      GoRoute(
        path: AppRoutes.authVerify,
        builder: (BuildContext context, GoRouterState state) =>
            const OtpScreen(),
      ),
      GoRoute(
        path: AppRoutes.authLogin,
        builder: (BuildContext context, GoRouterState state) =>
            const LoginScreen(),
      ),
      // F04: the one-time onboarding flow. A protected location (the
      // session gate applies below), reached right after a first login.
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (BuildContext context, GoRouterState state) =>
            OnboardingScreen(onCompleted: () => context.go(AppRoutes.home)),
      ),
      GoRoute(
        path: AppRoutes.profileLoadError,
        builder: (BuildContext context, GoRouterState state) =>
            const _ProfileLoadErrorScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell shell,
            ) {
              return AppShell(
                currentIndex: shell.currentIndex,
                onDestinationSelected: (int index) => shell.goBranch(
                  index,
                  // Tapping the active tab returns it to its root.
                  initialLocation: index == shell.currentIndex,
                ),
                child: shell,
              );
            },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.home,
                builder: (BuildContext context, GoRouterState state) =>
                    const HomeScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'records',
                    builder: (BuildContext context, GoRouterState state) =>
                        const RecordsListScreen(),
                    routes: <RouteBase>[
                      GoRoute(
                        path: 'new',
                        builder: (BuildContext context, GoRouterState state) =>
                            const ManualEntryScreen(),
                      ),
                    ],
                  ),
                  // DevicesScreen route removed
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.insights,
                builder: (BuildContext context, GoRouterState state) =>
                    const InsightsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.ai,
                builder: (BuildContext context, GoRouterState state) =>
                    const AiScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.reports,
                builder: (BuildContext context, GoRouterState state) =>
                    const ReportsScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: ':reportId',
                    builder: (BuildContext context, GoRouterState state) {
                      final int id =
                          int.tryParse(
                            state.pathParameters['reportId'] ?? '',
                          ) ??
                          0;
                      return ReportDetailScreen(reportId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.profile,
                builder: (BuildContext context, GoRouterState state) =>
                    const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      if (includeDevRoutes) ...<RouteBase>[
        GoRoute(
          path: AppRoutes.devGallery,
          builder: (BuildContext context, GoRouterState state) =>
              const GalleryScreen(),
        ),
        GoRoute(
          path: AppRoutes.devServerCheck,
          builder: (BuildContext context, GoRouterState state) =>
              const ServerCheckScreen(),
        ),
      ],
    ],
    // The session gate. Signed-out users only see auth screens; signed-in
    // users land on the Home tab. The status is read on every redirect so
    // the gate opens the moment [SessionController] settles.
    redirect: (BuildContext context, GoRouterState state) {
      final SessionStatus status = sessionStatus();
      // Auth routes: gated.
      if (_isAuthLocation(state.uri.path)) {
        if (status == SessionStatus.signedIn) {
          return AppRoutes.home;
        }
        return null; // signedOut or restoring: show the auth screen.
      }
      // Protected shell: only reachable when signed in.
      if (status == SessionStatus.signedIn) {
        return null;
      }
      return AppRoutes.authWelcome;
    },
  );
}

/// Returns true when [location] is any of the F03 auth routes.
bool _isAuthLocation(String? location) {
  if (location == null) return false;
  return location == AppRoutes.authWelcome ||
      location == AppRoutes.authSignUp ||
      location == AppRoutes.authVerify ||
      location == AppRoutes.authLogin;
}

/// Shown when the profile could not be loaded after sign-in. Never shows Home.
class _ProfileLoadErrorScreen extends ConsumerWidget {
  const _ProfileLoadErrorScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    return AppScaffold(
      body: FriendlyError(
        title: l10n.errorTitle,
        message: l10n.errorBody,
        retryLabel: l10n.errorRetry,
        onRetry: () async {
          try {
            final ApiResult<ProfileDto> result = await ref
                .read(profileRepositoryProvider)
                .getProfile();
            if (!context.mounted) return;
            switch (result) {
              case ApiOk<ProfileDto>(:final ProfileDto data):
                GoRouter.of(
                  context,
                ).go(data.isComplete ? AppRoutes.home : AppRoutes.onboarding);
              case ApiErr<ProfileDto>():
                // stay on error screen
                break;
            }
          } catch (_) {
            // stay on error screen
          }
        },
      ),
    );
  }
}

/// Shown when no route matches. The path is never rendered: a URL is not
/// something to show a user, and rules.md bans showing raw server text.
class _RouteNotFoundScreen extends StatelessWidget {
  const _RouteNotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: EmptyState(
        icon: Icons.explore_off_outlined,
        title: context.l10n.routeNotFoundTitle,
        message: context.l10n.routeNotFoundBody,
        action: AppButton(
          label: context.l10n.backToHome,
          icon: Icons.home_outlined,
          onPressed: () => GoRouter.of(context).go(AppRoutes.home),
        ),
      ),
    );
  }
}
