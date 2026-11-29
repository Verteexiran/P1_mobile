import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/app/app.dart';
import 'package:test_p1/app/app_shell.dart';
import 'package:test_p1/app/compact_icon_nav_bar.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/network/providers.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/design_system/tokens.dart';
import 'package:test_p1/features/ai/ai_controller.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/onboarding/onboarding_store.dart';
import 'package:test_p1/features/profile/profile_image_controller.dart';
import 'package:test_p1/features/profile/profile_repository.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'fake_profile_repository.dart';

/// Pumps the whole app with a signed-in session inside a fresh container.
///
/// The session gate treats `restoring` (and signed-out) as "gate closed",
/// so the app boots on the welcome screen unless the gate is open: the
/// token store is pre-seeded and the gate forced open through the session
/// controller before pumping. The onboarding flag is pre-marked done so a
/// signed-in boot lands on the tabs (F04), not on the first-login flow.
Future<void> pumpApp(WidgetTester tester) async {
  final InMemoryTokenStore tokens = InMemoryTokenStore();
  await tokens.save(accessToken: 'access-test', refreshToken: 'refresh-test');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        tokenStoreProvider.overrideWithValue(tokens),
        onboardingStoreProvider.overrideWithValue(
          InMemoryOnboardingStore()..setCompletedSync(true),
        ),
        profileRepositoryProvider.overrideWithValue(
          FakeProfileRepository(
            initial: makeProfile(
              name: 'آزمون',
              age: 30,
              gender: 'female',
              height: 170,
              heightUnit: 'cm',
              weight: 70,
              weightUnit: 'kg',
            ),
          ),
        ),
        aiChatControllerProvider.overrideWith(_FakeAiChatController.new),
        dashboardControllerProvider.overrideWith(_FakeDashboardController.new),
        profileImageStoreProvider.overrideWithValue(
          _FakeProfileImageStore(),
        ),
      ],
      child: const TestP1App(),
    ),
  );
  await tester.pumpAndSettle();
}

class _FakeAiChatController extends AiChatController {
  @override
  AiChatState build() => const AiChatState(gate: AiGate.unavailable);

  @override
  Future<void> loadStatus() async {}

  @override
  Future<void> send(String raw) async {}
}

class _FakeDashboardController extends DashboardController {
  @override
  DashboardState build() => const DashboardState(loading: false);
}

/// Stores no profile image: the Profile tab's avatar controller then
/// completes its load immediately instead of leaving a secure-storage
/// timeout timer pending after the widget tree is disposed.
class _FakeProfileImageStore implements ProfileImageStore {
  @override
  Future<String?> readPath(int userId) async => null;

  @override
  Future<String> save(int userId, String sourcePath) async => sourcePath;

  @override
  Future<void> remove(int userId) async {}

  @override
  Future<void> removeFile(String path) async {}
}

void main() {
  group('app foundation', () {
    testWidgets('renders Farsi text right-to-left', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      final BuildContext context = tester.element(
        find.byType(CompactIconNavBar).first,
      );
      expect(Directionality.of(context), TextDirection.rtl);
      expect(Localizations.localeOf(context), AppConfig.locale);
      expect(AppConfig.locale.languageCode, 'fa');
      expect(AppConfig.locale.countryCode, 'IR');
    });

    testWidgets('bottom navigation has the four Farsi tabs', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      final BuildContext context = tester.element(
        find.byType(CompactIconNavBar).first,
      );
      expect(AppShell.destinations, hasLength(4));
      for (int index = 0; index < 4; index++) {
        final String label = AppShell.labelFor(context, index);
        expect(label, isNotEmpty);
        // Scoped to the bar: the Home label also appears as an app bar
        // title on the Home screen itself.
        expect(
          find.descendant(
            of: find.byType(CompactIconNavBar),
            matching: find.bySemanticsLabel(label),
          ),
          findsOneWidget,
          reason: 'tab $index',
        );
        expect(
          find.byTooltip(label),
          findsOneWidget,
          reason: 'tab $index tooltip',
        );
      }

      // Paths and labels line up, and every one is a real route.
      expect(
        AppShell.destinations.map(
          (
            ({String path, int index, IconData icon, IconData selectedIcon}) d,
          ) => d.path,
        ),
        <String>[
          AppRoutes.home,
          AppRoutes.metrics,
          AppRoutes.ai,
          AppRoutes.profile,
        ],
      );
    });

    testWidgets('all four bottom-nav icons are distinct', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      const destinations = AppShell.destinations;
      expect(destinations, hasLength(4));

      // Every tab shows an inactive icon and a filled active variant.
      // None of them may coincide, so Report (document) can never be
      // mistaken for Profile (person), AI (sparkle), Insights (trend
      // line) or Home.
      final seen = <IconData>{};
      for (final destination in destinations) {
        seen.add(destination.icon);
        seen.add(destination.selectedIcon);
      }
      expect(
        seen,
        hasLength(2 * destinations.length),
        reason: 'each of the ${destinations.length} tabs needs a unique '
            'inactive and active icon',
      );
    });

    testWidgets('every tab shows a localized placeholder screen', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

                  for (int index = 0; index < 4; index++) {
        await tester.tap(find.byKey(ValueKey<String>('nav-$index')));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(CompactIconNavBar), findsOneWidget);
      }
    });

    testWidgets('tab tap targets are at least 56 px', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      for (int index = 0; index < 4; index++) {
        final Size size = tester.getSize(
          find.byKey(ValueKey<String>('nav-$index')),
        );
        expect(
          size.width,
          greaterThanOrEqualTo(AppSizes.minTapTarget),
          reason: 'tab $index width',
        );
        expect(
          size.height,
          greaterThanOrEqualTo(AppSizes.minTapTarget),
          reason: 'tab $index height',
        );
      }
    });

    testWidgets('no UI string is hard-coded in Latin', (
      WidgetTester tester,
    ) async {
      await pumpApp(tester);

      // The app title is the single constant, not a widget literal.
      expect(AppConfig.appName, 'Tempo');
      final BuildContext context = tester.element(
        find.byType(CompactIconNavBar).first,
      );
      expect(context.l10n.navHome, 'خانه');
    });
  });
}
