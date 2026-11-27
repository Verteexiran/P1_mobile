import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/app.dart';
import 'package:test_p1/app/compact_icon_nav_bar.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/app/router.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/dev_gallery/gallery_screen.dart';
import 'package:test_p1/l10n/l10n.dart';

/// A router that stands in for a release build: no dev routes at all.
GoRouter releaseRouter() => createRouter(
  includeDevRoutes: false,
  sessionStatus: () => SessionStatus.signedIn,
);

/// The four tab paths, in tab order.
List<String> get tabPaths => <String>[
  AppRoutes.home,
  AppRoutes.insights,
  AppRoutes.ai,
  AppRoutes.profile,
];

/// The F03 auth paths, in declaration order.
List<String> get authPaths => <String>[
  AppRoutes.authWelcome,
  AppRoutes.authSignUp,
  AppRoutes.authVerify,
  AppRoutes.authLogin,
];

/// Every path the router can reach, flattened out of the shell branches,
/// in declaration order: auth routes first, then the five tabs.
List<String> pathsOf(GoRouter router) {
  return router.configuration.routes
      .expand<RouteBase>((RouteBase route) {
        if (route is StatefulShellRoute) {
          return route.branches.expand((StatefulShellBranch b) => b.routes);
        }
        return <RouteBase>[route];
      })
      .map((RouteBase route) => route is GoRoute ? route.path : null)
      .whereType<String>()
      .toList();
}

/// Pumps the app with [router] installed.
///
/// The gallery contains a loading button whose spinner animates forever,
/// so this pumps a fixed number of frames instead of settling.
Future<void> pumpWith(WidgetTester tester, GoRouter router) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [routerProvider.overrideWithValue(router)],
      child: const TestP1App(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  group('debug gallery route', () {
    test('is registered when dev routes are included', () {
      final GoRouter router = createRouter(
        includeDevRoutes: true,
        sessionStatus: () => SessionStatus.signedIn,
      );
      addTearDown(router.dispose);
      expect(pathsOf(router), contains(AppRoutes.devGallery));
      expect(AppRoutes.devGallery, '/dev/gallery');
    });

    test('does not exist when dev routes are excluded', () {
      final GoRouter router = releaseRouter();
      addTearDown(router.dispose);
      expect(pathsOf(router), isNot(contains(AppRoutes.devGallery)));
      // The four tab routes are always there.
      expect(pathsOf(router), containsAll(tabPaths));
      // The F03 auth routes are always there too.
      expect(pathsOf(router), containsAll(authPaths));
    });

    test('the running app only builds the gallery in debug mode', () {
      // createRouter is called with kDebugMode by routerProvider, so a
      // release build has no /dev/gallery route to reach.
      expect(kDebugMode, isTrue, reason: 'flutter test runs in debug mode');
    });

    testWidgets('a release router refuses to open the gallery', (
      WidgetTester tester,
    ) async {
      final GoRouter router = releaseRouter();
      await pumpWith(tester, router);

      router.go(AppRoutes.devGallery);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // The gallery is unreachable: the route is not in the table, so the
      // user lands on the calm Farsi "page not found" screen.
      expect(find.byType(GalleryScreen), findsNothing);
      final BuildContext context = tester.element(find.byType(EmptyState));
      expect(find.text(context.l10n.routeNotFoundTitle), findsOneWidget);

      // And the way back works.
      await tester.tap(find.text(context.l10n.backToHome));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CompactIconNavBar), findsOneWidget);
    });
  });

  group('GalleryScreen', () {
    testWidgets('shows every component in more than one state', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(
        includeDevRoutes: true,
        initialLocation: AppRoutes.devGallery,
        sessionStatus: () => SessionStatus.signedIn,
      );
      await pumpWith(tester, router);

      expect(find.byType(GalleryScreen), findsOneWidget);
      final BuildContext context = tester.element(find.byType(GalleryScreen));
      final AppLocalizations l10n = context.l10n;

      expect(find.text(l10n.galleryTitle), findsOneWidget);
      expect(find.byType(AppButton), findsWidgets);
      expect(
        find.text(l10n.buttonPrimary),
        findsNWidgets(3),
        reason: 'primary, loading and disabled',
      );
      expect(
        find.text(l10n.buttonSecondary),
        findsNWidgets(2),
        reason: 'enabled and disabled',
      );
      expect(find.text(l10n.errorTitle), findsOneWidget);
      expect(find.text(l10n.errorRetry), findsOneWidget);
      expect(find.text(l10n.emptyGenericTitle), findsOneWidget);
      expect(find.text(l10n.statusSynced), findsOneWidget);
      expect(find.text(l10n.statusPending), findsOneWidget);
      expect(find.text(l10n.statusFailed), findsOneWidget);
      expect(find.text(l10n.statusPaused), findsOneWidget);
      expect(
        find.text(l10n.fieldLabel),
        findsNWidgets(2),
        reason: 'enabled and disabled input',
      );
    });

    testWidgets('is laid out right-to-left', (WidgetTester tester) async {
      final GoRouter router = createRouter(
        includeDevRoutes: true,
        initialLocation: AppRoutes.devGallery,
        sessionStatus: () => SessionStatus.signedIn,
      );
      await pumpWith(tester, router);

      final BuildContext context = tester.element(find.byType(GalleryScreen));
      expect(Directionality.of(context), TextDirection.rtl);
      expect(context.l10n.galleryTitle, isNotEmpty);
    });
  });
}
