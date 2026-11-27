import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/app.dart';
import 'package:test_p1/app/compact_icon_nav_bar.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/app/router.dart';
import 'package:test_p1/core/network/providers.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/auth/login_screen.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/auth/welcome_screen.dart';
import 'package:test_p1/features/onboarding/onboarding_store.dart';
import 'package:test_p1/features/profile/profile_repository.dart';

import 'fake_profile_repository.dart';

/// Pumps the whole app with [router] installed.
Future<void> pumpWithRouter(WidgetTester tester, GoRouter router) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [routerProvider.overrideWithValue(router)],
      child: const TestP1App(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('session gate redirect', () {
    testWidgets('signed out: a protected route lands on welcome', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(
        includeDevRoutes: false,
        initialLocation: AppRoutes.home,
        sessionStatus: () => SessionStatus.signedOut,
      );
      addTearDown(router.dispose);

      await pumpWithRouter(tester, router);

      // The shell never renders for a signed-out user.
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(CompactIconNavBar), findsNothing);
    });

    testWidgets('signed out: auth routes stay reachable', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(
        includeDevRoutes: false,
        initialLocation: AppRoutes.authLogin,
        sessionStatus: () => SessionStatus.signedOut,
      );
      addTearDown(router.dispose);

      await pumpWithRouter(tester, router);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsNothing);
    });

    testWidgets('signed in: the welcome route redirects to Home', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(
        includeDevRoutes: false,
        initialLocation: AppRoutes.authWelcome,
        sessionStatus: () => SessionStatus.signedIn,
      );
      addTearDown(router.dispose);

      await pumpWithRouter(tester, router);

      expect(find.byType(WelcomeScreen), findsNothing);
      expect(find.byType(CompactIconNavBar), findsOneWidget);
    });

    testWidgets('restoring keeps the gate closed (no protected flash)', (
      WidgetTester tester,
    ) async {
      final GoRouter router = createRouter(
        includeDevRoutes: false,
        initialLocation: AppRoutes.home,
        sessionStatus: () => SessionStatus.restoring,
      );
      addTearDown(router.dispose);

      await pumpWithRouter(tester, router);

      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(CompactIconNavBar), findsNothing);
    });
  });

  group('refresh failure (SignOutBus)', () {
    testWidgets('a failed refresh returns the user to welcome', (
      WidgetTester tester,
    ) async {
      // Boot signed in with stored tokens, exactly like a reopened app.
      final InMemoryTokenStore tokens = InMemoryTokenStore();
      await tokens.save(
        accessToken: 'access-test',
        refreshToken: 'refresh-test',
      );
      final ProviderContainer container = ProviderContainer.test(
        overrides: [
          tokenStoreProvider.overrideWithValue(tokens),
          // Signed-in boot must land on the tabs (F04 flag already set).
          onboardingStoreProvider.overrideWithValue(
            InMemoryOnboardingStore()..setCompletedSync(true),
          ),
          profileRepositoryProvider.overrideWithValue(
            FakeProfileRepository(
              initial: makeProfile(
                name: 'Salar',
                age: 30,
                gender: 'male',
                height: 175,
                heightUnit: 'cm',
                weight: 70,
                weightUnit: 'kg',
              ),
            ),
          ),
          dashboardControllerProvider.overrideWith(
            _FakeDashboardController.new,
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestP1App(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CompactIconNavBar), findsOneWidget);

      // F02 semantics: the client clears the tokens first, then broadcasts.
      await tokens.clear();
      container.read(signOutBusProvider).emit();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.byType(CompactIconNavBar), findsNothing);
      expect(await tokens.readAccess(), isNull);
    });
  });
}

class _FakeDashboardController extends DashboardController {
  @override
  DashboardState build() => const DashboardState(loading: false);
}
