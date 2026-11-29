/// Widget test for [MetricsScreen]: one tile per visible metric, and
/// `metricsNoValue` shown when nothing has been recorded yet.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/constants/visible_metrics.dart';
import 'package:test_p1/features/metrics/metrics_controller.dart';
import 'package:test_p1/features/metrics/metrics_screen.dart';
import 'package:test_p1/features/records/data/health_record_local.dart';
import 'package:test_p1/l10n/l10n.dart';

class _FakeMetricsController extends MetricsController {
  @override
  MetricsState build() =>
      const MetricsState(loading: false, values: <String, HealthRecordLocal>{});
}

void main() {
  group('MetricsScreen', () {
    testWidgets(
      'renders a tile for every visible metric and shows metricsNoValue when no data',
      (WidgetTester tester) async {
        // All eight tiles must be built so the per-metric keys are findable;
        // the default 800x600 surface only renders the first few grid rows.
        await TestWidgetsFlutterBinding.instance
            .setSurfaceSize(const Size(800, 1400));
        addTearDown(() => TestWidgetsFlutterBinding.instance
            .setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              metricsControllerProvider.overrideWith(
                _FakeMetricsController.new,
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: const <Locale>[AppConfig.locale],
              locale: AppConfig.locale,
              builder: (BuildContext context, Widget? child) => Directionality(
                textDirection: AppConfig.textDirection,
                child: child!,
              ),
              home: const MetricsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final AppLocalizations l = tester.element(
          find.byType(MetricsScreen),
        ).l10n;

        for (final String metric in kVisibleMetrics) {
          expect(
            find.byKey(ValueKey<String>('metrics-$metric')),
            findsOneWidget,
            reason: 'metric $metric',
          );
        }
        expect(
          find.text(l.metricsNoValue),
          findsNWidgets(kVisibleMetrics.length),
          reason: 'one no-value placeholder per visible metric',
        );
      },
    );
  });
}