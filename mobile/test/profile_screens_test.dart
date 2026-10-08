import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:test_p1/app/constants.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/auth_dtos.dart';
import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/core/network/providers.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/core/utils/jalali_dates.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/design_system/components/friendly_error.dart';
import 'package:test_p1/features/auth/auth_repository.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/onboarding/onboarding_screen.dart';
import 'package:test_p1/features/onboarding/onboarding_store.dart';
import 'package:test_p1/features/profile/change_password_screen.dart';
import 'package:test_p1/features/profile/profile_controller.dart';
import 'package:test_p1/features/profile/profile_edit_screen.dart';
import 'package:test_p1/features/profile/profile_repository.dart';
import 'package:test_p1/features/profile/profile_screen.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'fake_auth_repository.dart';
import 'fake_profile_repository.dart';

/// Taps [finder] after scrolling it into view: the edit/profile forms are
/// taller than the 600 px test viewport, so their bottom buttons would
/// otherwise miss the hit test. [scrollUntilVisible] drags the scrollable
/// in 200 px steps until the target is on screen (a jumped `ensureVisible`
/// can leave the target outside the viewport on the long Farsi forms).
///
/// `warnIfMissed` stays at its default `true`: a missed hit test fails
/// loudly instead of silently swallowing the tap and failing later on
/// an unrelated assertion.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  // Dismiss the soft keyboard first: after enterText the focused field
  // keeps the keyboard up, which shrinks the visible area and can pin the
  // target below the viewport no matter how far the form scrolls.
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
  // The outer scroll view, pinned explicitly when the target lives on a
  // scrolled form: the form's text fields own inner scrollables of their
  // own, so an unscoped scroll lookup throws "Too many elements" (or
  // grabs an inner scroller and never moves the outer view). Dialog
  // buttons have no scroller and go straight to the tap.
  final Finder scrollViews = find.byType(SingleChildScrollView);
  if (scrollViews.evaluate().isNotEmpty) {
    await tester.dragUntilVisible(
      finder,
      scrollViews.first,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
  }
  expect(finder, findsOneWidget);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Pumps [child] as the home screen of a Farsi/RTL MaterialApp, with the
/// scripted overrides installed.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const <Override>[],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: AppConfig.locale,
        supportedLocales: const <Locale>[AppConfig.locale],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        debugShowCheckedModeBanner: false,
        home: Directionality(
          textDirection: AppConfig.textDirection,
          child: child,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Same, but under a caller-owned container (tests that need to seed a
/// provider before the first frame).
Future<void> pumpScreenInContainer(
  WidgetTester tester,
  ProviderContainer container,
  Widget child,
) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: AppConfig.locale,
        supportedLocales: const <Locale>[AppConfig.locale],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        debugShowCheckedModeBanner: false,
        home: Directionality(
          textDirection: AppConfig.textDirection,
          child: child,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('onboarding screen', () {
    testWidgets('asks one question per step and can skip', (
      WidgetTester tester,
    ) async {
      await pumpScreen(
        tester,
        const OnboardingScreen(),
        overrides: <Override>[
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
          onboardingStoreProvider.overrideWithValue(InMemoryOnboardingStore()),
        ],
      );
      final AppLocalizations l10n = tester
          .element(find.byType(OnboardingScreen))
          .l10n;

      // Step 1: name.
      expect(find.text(l10n.onboardingName), findsOneWidget);
      await tester.enterText(find.byType(AppTextField).first, 'Salar');
      await tester.tap(find.widgetWithText(AppButton, l10n.authContinue));
      await tester.pumpAndSettle();

      // Step 2: age.
      expect(find.text(l10n.onboardingAge), findsOneWidget);
      expect(find.text(l10n.onboardingName), findsNothing);

      // Skipping still moves on - every step is optional.
      await tester.tap(find.widgetWithText(AppButton, l10n.authSkip));
      await tester.pumpAndSettle();

      // Step 3: gender, from the four contract chips.
      expect(find.text(l10n.onboardingGender), findsOneWidget);
      expect(find.text(l10n.genderFemale), findsOneWidget);
      expect(find.text(l10n.genderPreferNotToSay), findsOneWidget);
    });
  });

  group('profile edit screen', () {
    testWidgets('refuses an out-of-range age with a Farsi sentence', (
      WidgetTester tester,
    ) async {
      final ProfileDto starting = makeProfile(
        name: 'Salar',
        age: 30,
        gender: 'female',
      );
      final FakeProfileRepository repository = FakeProfileRepository(
        initial: starting,
      );
      bool saved = false;
      await pumpScreen(
        tester,
        ProfileEditScreen(profile: starting, onSaved: (_) => saved = true),
        overrides: <Override>[
          profileRepositoryProvider.overrideWithValue(repository),
        ],
      );
      final AppLocalizations l10n = tester
          .element(find.byType(ProfileEditScreen))
          .l10n;

      expect(find.text(l10n.profileEditTitle), findsOneWidget);
      // The form starts from the profile it was handed.
      expect(find.text('Salar'), findsOneWidget);

      // Second field is age: 200 is outside the contract's 0-130.
      await tester.enterText(find.byType(AppTextField).at(1), '200');
      await tapVisible(tester, find.widgetWithText(AppButton, l10n.authSave));

      expect(find.byType(FriendlyError), findsOneWidget);
      expect(find.text(l10n.profileErrorAgeRange), findsOneWidget);
      expect(saved, isFalse);
      expect(repository.updates, isEmpty);
    });

    testWidgets('saving a valid change PATCHes the diff and reports back', (
      WidgetTester tester,
    ) async {
      final FakeProfileRepository repository = FakeProfileRepository(
        initial: makeProfile(name: 'Salar', age: 30, gender: 'female'),
      );
      final ProviderContainer container = ProviderContainer.test(
        overrides: <Override>[
          profileRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(container.dispose);
      await container.read(profileControllerProvider.notifier).load();

      ProfileDto? reported;
      await pumpScreenInContainer(
        tester,
        container,
        ProfileEditScreen(
          profile: repository.profile,
          onSaved: (ProfileDto profile) => reported = profile,
        ),
      );
      final AppLocalizations l10n = tester
          .element(find.byType(ProfileEditScreen))
          .l10n;

      await tester.enterText(find.byType(AppTextField).first, 'Ali');
      await tapVisible(tester, find.widgetWithText(AppButton, l10n.authSave));

      expect(repository.updates, hasLength(1));
      expect(repository.updates.single, <String, Object?>{'name': 'Ali'});
      expect(reported, isNotNull);
      expect(reported?.name, 'Ali');
    });
  });

  group('change password screen', () {
    testWidgets('a mismatched confirmation is refused locally', (
      WidgetTester tester,
    ) async {
      final FakeAuthRepository fake = FakeAuthRepository();
      await pumpScreen(
        tester,
        const ChangePasswordScreen(),
        overrides: <Override>[authRepositoryProvider.overrideWithValue(fake)],
      );
      final AppLocalizations l10n = tester
          .element(find.byType(ChangePasswordScreen))
          .l10n;

      await tester.enterText(find.byType(AppTextField).at(0), 'current-secret');
      await tester.enterText(find.byType(AppTextField).at(1), 'new-secret-1');
      await tester.enterText(find.byType(AppTextField).at(2), 'different-1');
      await tapVisible(
        tester,
        find.widgetWithText(AppButton, l10n.authChangePasswordButton),
      );

      expect(find.text(l10n.authErrorPasswordMismatch), findsOneWidget);
      expect(fake.count('changePassword'), 0);
    });
  });

  group('profile screen', () {
    testWidgets('shows the profile in Persian digits and a Jalali date', (
      WidgetTester tester,
    ) async {
      const String updatedAt = '2026-01-02T03:04:05Z';
      final FakeProfileRepository repository = FakeProfileRepository(
        initial: makeProfile(
          name: 'Salar',
          age: 30,
          gender: 'female',
          height: 175,
          heightUnit: 'cm',
          weight: 70.5,
          weightUnit: 'kg',
          email: 'salar@example.com',
          updatedAt: updatedAt,
        ),
      );
      await pumpScreen(
        tester,
        const ProfileScreen(),
        overrides: <Override>[
          profileRepositoryProvider.overrideWithValue(repository),
        ],
      );
      final AppLocalizations l10n = tester
          .element(find.byType(ProfileScreen))
          .l10n;

      expect(find.text('Salar'), findsOneWidget);
      expect(find.text('۳۰'), findsOneWidget);
      expect(find.text(l10n.genderFemale), findsOneWidget);
      expect(find.text('۱۷۵ cm'), findsOneWidget);
      expect(find.text('۷۰.۵ kg'), findsOneWidget);
      expect(find.text('salar@example.com'), findsOneWidget);
      expect(find.text(JalaliDates.fromIso(updatedAt)), findsOneWidget);
      expect(find.widgetWithText(AppButton, l10n.profileEdit), findsOneWidget);
      expect(
        find.widgetWithText(AppButton, l10n.profileChangePassword),
        findsOneWidget,
      );
      expect(find.widgetWithText(AppButton, l10n.authLogout), findsOneWidget);
    });

    testWidgets('signing out clears the tokens even when the API fails', (
      WidgetTester tester,
    ) async {
      final InMemoryTokenStore tokens = InMemoryTokenStore();
      await tokens.save(accessToken: 'access-x', refreshToken: 'refresh-x');
      final FakeAuthRepository fake = FakeAuthRepository()
        ..queue(const ApiErr<OkResponseDto>(failure: ServerFailure()));
      final ProviderContainer container = ProviderContainer.test(
        overrides: <Override>[
          tokenStoreProvider.overrideWithValue(tokens),
          authRepositoryProvider.overrideWithValue(fake),
          profileRepositoryProvider.overrideWithValue(
            FakeProfileRepository(initial: makeProfile(name: 'Salar')),
          ),
        ],
      );
      addTearDown(container.dispose);

      await pumpScreenInContainer(tester, container, const ProfileScreen());
      final AppLocalizations l10n = tester
          .element(find.byType(ProfileScreen))
          .l10n;

      await tapVisible(tester, find.widgetWithText(AppButton, l10n.authLogout));
      expect(find.text(l10n.profileLogoutTitle), findsOneWidget);

      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(AppButton, l10n.profileLogoutConfirm),
        ),
      );

      expect(fake.count('logout'), 1);
      expect(await tokens.readAccess(), isNull);
      expect(await tokens.readRefresh(), isNull);
      expect(
        container.read(sessionControllerProvider),
        SessionStatus.signedOut,
      );
    });
  });
}
