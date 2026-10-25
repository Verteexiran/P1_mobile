import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/features/home/dashboard_controller.dart';
import 'package:test_p1/features/home/home_screen.dart';
import 'package:test_p1/l10n/l10n.dart';

class _NoopDashboard extends DashboardController {
  @override
  DashboardState build() => const DashboardState(loading: false);
}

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
}
