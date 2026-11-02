import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/app_shell.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/ai/ai_screen.dart';
import 'package:test_p1/features/auth/login_screen.dart';
import 'package:test_p1/features/auth/otp_screen.dart';
import 'package:test_p1/features/auth/welcome_screen.dart';
import 'package:test_p1/features/auth/sign_up_screen.dart';
import 'package:test_p1/features/home/home_screen.dart';
import 'package:test_p1/features/insights/insights_screen.dart';
import 'package:test_p1/features/onboarding/onboarding_screen.dart';
import 'package:test_p1/features/profile/profile_screen.dart';
import 'package:test_p1/features/reports/presentation/reports_tab.dart';

/// A simple widget for undefined routes.
class _RouteNotFoundScreen extends StatelessWidget {
  const _RouteNotFoundScreen();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: Text('Route not found')));
}

/// The app router.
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
      // F04: the one-time onboarding flow.
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (BuildContext context, GoRouterState state) =>
            OnboardingScreen(onCompleted: () => sessionStatus()),
      ),
      // ---- Tab shell (five tabs, each with its own navigation stack) ----
      StatefulShellRoute.indexedStack(
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.home,
                builder: (BuildContext context, GoRouterState state) =>
                    const HomeScreen(),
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
                    const ReportsTab(),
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
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return AppShell(
                currentIndex: navigationShell.currentIndex,
                onDestinationSelected: (int index) {
                  navigationShell.goBranch(index);
                },
                child: navigationShell,
              );
            },
      ),
    ],
  );
}
