import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/design_system/components/app_list.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/home/home_screen.dart';
import 'package:test_p1/l10n/l10n.dart';

void main() {
  testWidgets('Home screen does not render a device entry', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dashboardControllerProvider.overrideWith(_NoopDashboard.new),
        ],
        child: const MaterialApp(
          locale: AppConfig.locale,
          supportedLocales: <Locale>[AppConfig.locale],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          debugShowCheckedModeBanner: false,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: HomeScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('دستگاه‌ها'), findsNothing);
    expect(find.text('وضعیت دستگاه'), findsNothing);
  });
  testWidgets('Home bottom group renders exactly two AppListRow widgets', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dashboardControllerProvider.overrideWith(_NoopDashboard.new),
        ],
        child: const MaterialApp(
          locale: AppConfig.locale,
          supportedLocales: <Locale>[AppConfig.locale],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          debugShowCheckedModeBanner: false,
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: HomeScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppListRow), findsNWidgets(2));
  });

  testWidgets('tapping AI row navigates to AI route', (WidgetTester tester) async {
    final GoRouter router = GoRouter(
      initialLocation: AppRoutes.home,
      routes: <RouteBase>[
        GoRoute(path: AppRoutes.home, builder: (_, __) => const HomeScreen()),
        GoRoute(path: AppRoutes.ai, builder: (_, __) => const SizedBox.shrink()),
      ],
    );
    addTearDown(router.dispose);

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: <Override>[
          dashboardControllerProvider.overrideWith(_NoopDashboard.new),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: AppConfig.locale,
          supportedLocales: const <Locale>[AppConfig.locale],
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          debugShowCheckedModeBanner: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('از هوش مصنوعی بپرس'));
    await tester.pumpAndSettle();

    expect(router.routeInformationProvider.value.uri.path, AppRoutes.ai);
  });
}

class _NoopDashboard extends DashboardController {
  @override
  DashboardState build() => const DashboardState(loading: false);
}
