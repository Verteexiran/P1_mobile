import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_card.dart';
import 'package:test_p1/design_system/components/app_progress_bar.dart';
import 'package:test_p1/design_system/components/app_scaffold.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/empty_state.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/design_system/components/status_pill.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/design_system/tokens.dart';

/// Wraps [child] in the app's dark theme.
Widget harness(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('fa', 'IR'),
    home: Scaffold(body: child),
  );
}

void main() {
  group('AppButton', () {
    for (final AppButtonVariant variant in AppButtonVariant.values) {
      testWidgets('${variant.name} button is at least 64 px tall', (
        WidgetTester tester,
      ) async {
        await tester.pumpWidget(
          harness(
            AppButton(label: 'ادامه', variant: variant, onPressed: () {}),
          ),
        );

        final Size size = tester.getSize(find.byType(AppButton));
        expect(size.height, greaterThanOrEqualTo(64));
        expect(size.height, greaterThanOrEqualTo(AppSizes.buttonMinHeight));
      });
    }

    testWidgets('has a 16 px radius', (WidgetTester tester) async {
      await tester.pumpWidget(
        harness(AppButton(label: 'ادامه', onPressed: () {})),
      );

      final Material material = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(AppButton),
              matching: find.byType(Material),
            )
            .first,
      );
      final BorderRadius radius = material.borderRadius as BorderRadius;
      expect(radius.topLeft.x, AppRadii.button);
    });

    testWidgets('loading state blocks taps and shows a spinner', (
      WidgetTester tester,
    ) async {
      bool tapped = false;
      await tester.pumpWidget(
        harness(
          AppButton(
            label: 'ادامه',
            isLoading: true,
            onPressed: () => tapped = true,
          ),
        ),
      );
      // The spinner animates forever, so pump once instead of settling.
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(AppButton), warnIfMissed: false);
      expect(tapped, isFalse);
    });

    testWidgets('disabled state dims the label', (WidgetTester tester) async {
      await tester.pumpWidget(
        harness(const AppButton(label: 'ادامه', onPressed: null)),
      );

      final Text label = tester.widget<Text>(find.text('ادامه'));
      expect(label.style?.color, const Color(0xFF4F7565));
    });
  });

  group('AppCard', () {
    testWidgets('uses radius 20 and a 1 px outline', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(harness(const AppCard(child: Text('متن'))));

      final DecoratedBox box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(AppCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final BoxDecoration decoration = box.decoration as BoxDecoration;
      expect(
        (decoration.borderRadius! as BorderRadius).topLeft.x,
        AppRadii.card,
      );
      final Border border = decoration.border! as Border;
      expect(border.top.width, AppSizes.borderWidth);
      expect(border.top.color, const Color(0xFF1F3F34));
    });
  });

  group('AppProgressBar', () {
    testWidgets('is 8 px tall with a success fill', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(harness(const AppProgressBar(value: 0.5)));

      final AnimatedContainer fill = tester.widget<AnimatedContainer>(
        find.byKey(const ValueKey<String>('progress-fill')),
      );
      expect(fill.constraints?.maxHeight, AppSizes.progressBarHeight);
      expect(fill.constraints?.maxHeight, 8);
      // And the rendered bar really is 8 px on screen.
      expect(
        tester
            .getSize(find.byKey(const ValueKey<String>('progress-fill')))
            .height,
        8,
      );
    });

    testWidgets('fills in success over a sunken track', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(harness(const AppProgressBar(value: 0.5)));

      final AnimatedContainer container = tester.widget<AnimatedContainer>(
        find.byKey(const ValueKey<String>('progress-fill')),
      );
      expect((container.decoration as BoxDecoration).color, const Color(0xFF7FD6A8));

      final Container track = tester.widget<Container>(
        find.byKey(const ValueKey<String>('progress-track')),
      );
      expect(track.color, const Color(0xFF0A1D16));
    });

    testWidgets('clamps a value above the total', (WidgetTester tester) async {
      await tester.pumpWidget(
        harness(const AppProgressBar(value: 5, total: 2)),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('StatusPill', () {
    testWidgets('pairs an icon with its text', (WidgetTester tester) async {
      await tester.pumpWidget(
        harness(
          const StatusPill(
            label: 'همگام‌سازی‌شده',
            icon: Icons.cloud_done_outlined,
            tone: StatusTone.success,
          ),
        ),
      );

      expect(find.byIcon(Icons.cloud_done_outlined), findsOneWidget);
      expect(find.text('همگام‌سازی‌شده'), findsOneWidget);
    });
  });

  group('FriendlyError', () {
    testWidgets('shows an icon, the message and a retry action', (
      WidgetTester tester,
    ) async {
      bool retried = false;
      await tester.pumpWidget(
        harness(
          FriendlyError(
            title: 'مشکلی پیش آمد',
            message: 'بیایید دوباره تلاش کنیم.',
            retryLabel: 'تلاش دوباره',
            onRetry: () => retried = true,
          ),
        ),
      );

      expect(find.byIcon(Icons.info_outline), findsOneWidget);
      expect(find.text('مشکلی پیش آمد'), findsOneWidget);
      expect(find.text('بیایید دوباره تلاش کنیم.'), findsOneWidget);

      await tester.tap(find.text('تلاش دوباره'));
      await tester.pump();
      expect(retried, isTrue);
    });

    test('errors use the coral token, never a harsh red', () {
      expect(AppColors.error, const Color(0xFFE8A090));
      expect(AppColors.error, isNot(const Color(0xFFFF0000)));
      expect(AppColors.errorSoft, const Color(0xFF3A2A28));
    });
  });

  group('EmptyState', () {
    testWidgets('shows an icon and an inviting Farsi sentence', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        harness(
          const SizedBox(
            height: 400,
            child: EmptyState(
              icon: Icons.inbox_outlined,
              title: 'هنوز چیزی اینجا نیست',
              message: 'وقتی داده‌ای اضافه شود، همین‌جا نمایش داده می‌شود.',
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
      expect(find.text('هنوز چیزی اینجا نیست'), findsOneWidget);
      expect(
        find.text('وقتی داده‌ای اضافه شود، همین‌جا نمایش داده می‌شود.'),
        findsOneWidget,
      );
    });
  });

  group('AppTextField', () {
    testWidgets('has a 12 px radius and a primary focus ring', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(harness(const AppTextField(label: 'عنوان')));

      final TextField field = tester.widget<TextField>(find.byType(TextField));
      final OutlineInputBorder enabled =
          field.decoration!.enabledBorder! as OutlineInputBorder;
      expect(enabled.borderRadius.topLeft.x, 12);
      expect(enabled.borderRadius.topLeft.x, AppRadii.textField);

      await tester.tap(find.byType(TextField));
      // The blinking cursor animates forever, so pump instead of settling.
      await tester.pump(const Duration(milliseconds: 300));
      // Re-read after the focus rebuild.
      final TextField focused = tester.widget<TextField>(
        find.byType(TextField),
      );
      final OutlineInputBorder focusedBorder =
          focused.decoration!.focusedBorder! as OutlineInputBorder;
      expect(focusedBorder.borderSide.color, const Color(0xFFBCEFD3));
    });
  });

  group('AppScaffold', () {
    testWidgets('applies the dark background and the app bar title', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const AppScaffold(title: 'خانه', body: SizedBox.shrink()),
        ),
      );

      expect(find.text('خانه'), findsOneWidget);
      final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFF06130E));
    });
  });

  group('theme tokens', () {
    test('keep the Emerald Noir palette', () {
      expect(AppColors.background, const Color(0xFF06130E));
      expect(AppColors.surface, const Color(0xFF0D261E));
      expect(AppColors.surfaceElevated, const Color(0xFF0A1D16));
      expect(AppColors.surfaceSunken, const Color(0xFF0A1D16));
      expect(AppColors.outline, const Color(0xFF1F3F34));
      expect(AppColors.outlineStrong, const Color(0xFF2E5B4A));
      expect(AppColors.text, const Color(0xFFFFFFFF));
      expect(AppColors.textMuted, const Color(0xFFA9C7B8));
      expect(AppColors.textSubtle, const Color(0xFF7FA894));
      expect(AppColors.disabled, const Color(0xFF4F7565));
      expect(AppColors.primary, const Color(0xFFBCEFD3));
      expect(AppColors.primaryPressed, const Color(0xFFA5DFC0));
      expect(AppColors.primarySoft, const Color(0xFF14392D));
      expect(AppColors.success, const Color(0xFF7FD6A8));
      expect(AppColors.successSoft, const Color(0xFF0F3328));
      expect(AppColors.berry, const Color(0xFF8172D2));
      expect(AppColors.berrySoft, const Color(0xFF2A2750));
    });

    test('never reach a text size below the 13 px floor', () {
      final List<TextStyle> styles = <TextStyle>[
        AppTypeScale.h1,
        AppTypeScale.h2,
        AppTypeScale.h3,
        AppTypeScale.body,
        AppTypeScale.bodyMedium,
        AppTypeScale.small,
        AppTypeScale.smallMedium,
        AppTypeScale.caption,
      ];
      for (final TextStyle style in styles) {
        expect(style.fontSize, greaterThanOrEqualTo(13), reason: '$style');
      }
    });

    test('shorten motion to 120 ms when reduced motion is requested', () {
      expect(AppMotion.standard, const Duration(milliseconds: 240));
      expect(AppMotion.reduced, const Duration(milliseconds: 120));
    });
  });
}
