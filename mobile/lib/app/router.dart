import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/app_shell.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/features/ai/ai_screen.dart';
import 'package:test_p1/features/dev_gallery/gallery_screen.dart';
import 'package:test_p1/features/dev_server_check/server_check_screen.dart';
import 'package:test_p1/features/home/home_screen.dart';
import 'package:test_p1/features/insights/insights_screen.dart';
import 'package:test_p1/features/profile/profile_screen.dart';
import 'package:test_p1/features/reports/reports_screen.dart';
import 'package:test_p1/l10n/l10n.dart';

/// The app router.
///
/// Five tabs live in a [StatefulShellRoute] so each tab keeps its own
/// navigation stack. The debug gallery sits outside the shell and is only
/// added when [includeDevRoutes] is true, which is [kDebugMode] in the
/// running app: a release build has no `/dev/gallery` route at all.
GoRouter createRouter({
  required bool includeDevRoutes,
  String initialLocation = AppRoutes.home,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    debugLogDiagnostics: false,
    // An unknown location (for example /dev/gallery in a release build)
    // gets a calm Farsi screen with a way back, never a raw Flutter error.
    errorBuilder: (BuildContext context, GoRouterState state) =>
        const _RouteNotFoundScreen(),
    routes: <RouteBase>[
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
  );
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
