/// Light-mode token coverage for the bugfix task.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/design_system/tokens.dart';

void main() {
  test('light tokens differ from dark tokens', () {
    final AppThemeTokens light = lightThemeTokens();
    final AppThemeTokens dark = darkThemeTokens();
    expect(light.surface, isNot(dark.surface));
    expect(light.text, isNot(dark.text));
    expect(light.surfaceElevated, isNot(dark.surfaceElevated));
  });

  testWidgets('light theme exposes tokens via extension', (
    WidgetTester tester,
  ) async {
    late AppThemeTokens captured;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(isDarkMode: false),
        home: Builder(
          builder: (BuildContext context) {
            captured = context.tokens;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(captured.surface, lightThemeTokens().surface);
    expect(captured.text, lightThemeTokens().text);
  });

  testWidgets('light palette is readable dark-on-light', (
    WidgetTester tester,
  ) async {
    final AppThemeTokens light = lightThemeTokens();
    // Dark text on near-white surfaces: luminance contrast sanity.
    expect(ThemeData.estimateBrightnessForColor(light.text), Brightness.dark);
    expect(
      ThemeData.estimateBrightnessForColor(light.surface),
      Brightness.light,
    );
    expect(
      ThemeData.estimateBrightnessForColor(light.surfaceElevated),
      Brightness.light,
    );
    expect(light.text, isNot(light.surface));
    expect(light.textMuted, isNot(light.surfaceSunken));
  });
}
