import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/features/reports/new_report_draft.dart';
import 'package:test_p1/features/reports/new_report_form.dart';
import 'package:test_p1/l10n/l10n.dart';

/// P1: request button shows short label, keeps full semantics, no overflow
/// at 360 dp width with text scale 1.3 in light and dark themes.
void main() {
  Future<void> pumpForm(WidgetTester t, {required bool isDark}) async {
    t.view.physicalSize = const Size(360 * 3, 800 * 3);
    t.view.devicePixelRatio = 3.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 800),
            textScaler: TextScaler.linear(1.3),
          ),
          child: MaterialApp(
            locale: AppConfig.locale,
            supportedLocales: const <Locale>[AppConfig.locale],
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: isDark ? AppTheme.dark : AppTheme.light,
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(body: SizedBox(width: 360, child: _FormHost())),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  for (final bool isDark in <bool>[false, true]) {
    testWidgets('request button short label, full semantics, no overflow '
        '(${isDark ? 'dark' : 'light'})', (WidgetTester t) async {
      await pumpForm(t, isDark: isDark);

      expect(find.text('درخواست'), findsOneWidget);
      expect(find.text('درخواست گزارش'), findsNothing);

      expect(
        find.byWidgetPredicate(
          (Widget w) => w is Semantics && w.properties.label == 'درخواست گزارش',
        ),
        findsOneWidget,
      );

      expect(t.takeException(), isNull);
      final Text label = t.widget<Text>(find.text('درخواست'));
      expect(label.overflow, TextOverflow.ellipsis);
      expect(label.maxLines, 1);
      final RenderObject render = t.renderObject(find.text('درخواست'));
      expect(render, isA<RenderParagraph>());
      expect((render as RenderParagraph).didExceedMaxLines, isFalse);

      expect(find.widgetWithIcon(AppButton, Icons.add), findsOneWidget);
    });
  }
}

class _FormHost extends ConsumerStatefulWidget {
  @override
  ConsumerState<_FormHost> createState() => _FormHostState();
}

class _FormHostState extends ConsumerState<_FormHost> {
  late final NewReportDraft _draft = NewReportDraft(ref);

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NewReportForm(draft: _draft);
  }
}
