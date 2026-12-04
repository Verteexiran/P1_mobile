import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/design_system/components/value_text.dart';
import 'package:test_p1/design_system/theme.dart';
import 'package:test_p1/features/profile/profile_identity.dart';

Widget harness(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    locale: const Locale('fa', 'IR'),
    home: Scaffold(
      body: Directionality(textDirection: TextDirection.rtl, child: child),
    ),
  );
}

void main() {
  testWidgets('shows the name and renders email and phone as LtrText', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      harness(
        ProfileIdentity(
          name: 'Sara',
          email: 'a@b.com',
          phone: '09120000000',
          onPhotoTap: () {},
        ),
      ),
    );
    expect(find.text('Sara'), findsOneWidget);
    expect(find.widgetWithText(LtrText, 'a@b.com'), findsOneWidget);
    expect(find.byType(LtrText), findsNWidgets(2));
  });

  testWidgets('omits email and phone when they are null', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      harness(ProfileIdentity(name: 'Sara', onPhotoTap: () {})),
    );
    expect(find.byType(LtrText), findsNothing);
  });

  testWidgets('tapping the camera button calls onPhotoTap', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    await tester.pumpWidget(
      harness(ProfileIdentity(name: 'Sara', onPhotoTap: () => taps++)),
    );
    await tester.tap(find.byIcon(Icons.photo_camera_outlined));
    expect(taps, 1);
  });
}