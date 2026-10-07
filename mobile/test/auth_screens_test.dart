import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:test_p1/app/app.dart';
import 'package:test_p1/app/constants.dart';
import 'package:test_p1/app/router.dart';
import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/api_client.dart';
import 'package:test_p1/core/network/auth_dtos.dart';
import 'package:test_p1/core/network/providers.dart';
import 'package:test_p1/core/network/token_store.dart';
import 'package:test_p1/core/utils/persian_numbers.dart';
import 'package:test_p1/design_system/components/app_button.dart';
import 'package:test_p1/design_system/components/app_text_field.dart';
import 'package:test_p1/features/auth/auth_controller.dart';
import 'package:test_p1/features/auth/auth_repository.dart';
import 'package:test_p1/features/auth/login_screen.dart';
import 'package:test_p1/features/auth/otp_screen.dart';
import 'package:test_p1/features/auth/session_controller.dart';
import 'package:test_p1/features/auth/sign_up_screen.dart';
import 'package:test_p1/features/auth/welcome_screen.dart';
import 'package:test_p1/l10n/l10n.dart';

import 'fake_auth_repository.dart';

/// Pumps the whole app at [location] with a scripted repository, starting
/// from the signed-out state so the session gate keeps the auth routes open.
/// The real router is installed: screens call `context.go` on success.
Future<void> pumpAuthRoute(
  WidgetTester tester,
  String location, {
  required FakeAuthRepository fakeRepo,
  required InMemoryTokenStore tokens,
}) async {
  final GoRouter router = createRouter(
    includeDevRoutes: false,
    sessionStatus: () => SessionStatus.signedOut,
  );
  addTearDown(router.dispose);
  router.go(location);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(fakeRepo),
        tokenStoreProvider.overrideWithValue(tokens),
        routerProvider.overrideWithValue(router),
      ],
      child: const TestP1App(),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  group('auth screens', () {
    late FakeAuthRepository fakeRepo;
    late InMemoryTokenStore tokens;

    setUp(() {
      fakeRepo = FakeAuthRepository();
      tokens = InMemoryTokenStore();
    });

    testWidgets('welcome shows both paths plus the social row', (
      WidgetTester tester,
    ) async {
      await pumpAuthRoute(
        tester,
        AppRoutes.authWelcome,
        fakeRepo: fakeRepo,
        tokens: tokens,
      );

      final BuildContext context = tester.element(find.byType(WelcomeScreen));
      final AppLocalizations l10n = context.l10n;
      expect(find.text(AppConfig.appName), findsOneWidget);
      expect(find.text(l10n.authWelcomeTitle), findsOneWidget);
      expect(find.text(l10n.authWelcomeBody), findsOneWidget);
      expect(find.text(l10n.authSignUpButton), findsOneWidget);
      expect(find.text(l10n.authLoginButton), findsOneWidget);
      expect(find.text(l10n.authOrContinueWith), findsOneWidget);
      expect(find.text(l10n.authGoogle), findsOneWidget);
      expect(find.text(l10n.authApple), findsOneWidget);
      expect(Directionality.of(context), TextDirection.rtl);
    });

    testWidgets('sign-up validates locally and calls the repository', (
      WidgetTester tester,
    ) async {
      fakeRepo.queue(
        const ApiOk<SignupResponseDto>(
          data: SignupResponseDto(
            status: 'pending_verification',
            user: AuthUserDto(
              id: 7,
              email: 'sara@example.com',
              phone: '',
              displayName: 'Sara',
            ),
            verification: VerificationChallengeDto(
              channel: 'email',
              target: 'sara@example.com',
              expiresInSeconds: 300,
            ),
          ),
        ),
      );
      await pumpAuthRoute(
        tester,
        AppRoutes.authSignUp,
        fakeRepo: fakeRepo,
        tokens: tokens,
      );

      final BuildContext context = tester.element(find.byType(SignUpScreen));
      final AppLocalizations l10n = context.l10n;
      expect(find.text(l10n.authSignUpTitle), findsWidgets);
      expect(find.byType(AppTextField), findsNWidgets(2));

      // Empty submit: local validation, no network.
      await tester.tap(find.text(l10n.authContinue));
      await tester.pump();
      expect(fakeRepo.count('signUp'), 0);

      // Valid form: the repository is called once.
      await tester.enterText(
        find.byType(AppTextField).first,
        'sara@example.com',
      );
      await tester.enterText(find.byType(AppTextField).last, 'SuperSecret1');
      await tester.tap(find.text(l10n.authContinue));
      await tester.pump();
      expect(fakeRepo.count('signUp'), 1);
      expect(
        fakeRepo.lastArgs('signUp')!['identifier.value'],
        'sara@example.com',
      );
    });

    testWidgets('login validates locally and calls the repository', (
      WidgetTester tester,
    ) async {
      await pumpAuthRoute(
        tester,
        AppRoutes.authLogin,
        fakeRepo: fakeRepo,
        tokens: tokens,
      );

      final BuildContext context = tester.element(find.byType(LoginScreen));
      final AppLocalizations l10n = context.l10n;
      expect(find.text(l10n.authLoginTitle), findsWidgets);

      // Empty submit: local validation, no network. The label doubles as
      // the app bar title, so scope the finder to the button itself.
      final Finder loginButton = find.widgetWithText(
        AppButton,
        l10n.authLoginButton,
      );
      await tester.tap(loginButton);
      await tester.pump();
      expect(fakeRepo.count('login'), 0);

      fakeRepo.queue(
        const ApiErr<SessionResponseDto>(failure: UnknownFailure()),
      );
      await tester.enterText(
        find.byType(AppTextField).first,
        'sara@example.com',
      );
      await tester.enterText(find.byType(AppTextField).last, 'SuperSecret1');
      await tester.tap(loginButton);
      await tester.pump();
      expect(fakeRepo.count('login'), 1);
    });

    testWidgets('otp shows the empty state without a pending signup', (
      WidgetTester tester,
    ) async {
      await pumpAuthRoute(
        tester,
        AppRoutes.authVerify,
        fakeRepo: fakeRepo,
        tokens: tokens,
      );

      final BuildContext context = tester.element(find.byType(OtpScreen));
      final AppLocalizations l10n = context.l10n;
      // No challenge handed over: the calm "nothing pending" screen.
      expect(find.text(l10n.authErrorNotFound), findsOneWidget);
      expect(find.text(l10n.authSignUpButton), findsOneWidget);
    });

    testWidgets('otp shows the challenge when the controller holds one', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = ProviderContainer.test(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
          tokenStoreProvider.overrideWithValue(tokens),
        ],
      );
      container
          .read(otpProvider.notifier)
          .begin(
            challenge: const VerificationChallengeDto(
              channel: 'email',
              target: 'sara@example.com',
              expiresInSeconds: 300,
            ),
            identifier: const AuthIdentifier.email('sara@example.com'),
          );

      // try/finally, not addTearDown: the cooldown ticker must be stopped
      // before the test body returns or the binding reports a pending timer.
      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: ThemeData.dark(),
              locale: AppConfig.locale,
              supportedLocales: const <Locale>[AppConfig.locale],
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const Directionality(
                textDirection: AppConfig.textDirection,
                child: OtpScreen(),
              ),
            ),
          ),
        );
        await tester.pump();

        final BuildContext context = tester.element(find.byType(OtpScreen));
        final AppLocalizations l10n = context.l10n;
        expect(find.text(l10n.authOtpTitle), findsWidgets);
        expect(
          find.text(l10n.authOtpSentEmail('sara@example.com')),
          findsOneWidget,
        );
        expect(find.byType(AppTextField), findsOneWidget);
        expect(find.text(l10n.authVerifyButton), findsOneWidget);
      } finally {
        container.dispose();
      }
    });

    testWidgets('otp cooldown ticks to zero and unlocks resend', (
      WidgetTester tester,
    ) async {
      final ProviderContainer container = ProviderContainer.test(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
          tokenStoreProvider.overrideWithValue(tokens),
        ],
      );
      // try/finally: begin() arms a 1 s ticker that must not outlive the test.
      try {
        container
            .read(otpProvider.notifier)
            .begin(
              challenge: const VerificationChallengeDto(
                channel: 'email',
                target: 'sara@example.com',
                expiresInSeconds: 300,
              ),
              identifier: const AuthIdentifier.email('sara@example.com'),
            );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: ThemeData.dark(),
              locale: AppConfig.locale,
              supportedLocales: const <Locale>[AppConfig.locale],
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: const Directionality(
                textDirection: AppConfig.textDirection,
                child: OtpScreen(),
              ),
            ),
          ),
        );
        await tester.pump();

        final BuildContext context = tester.element(find.byType(OtpScreen));
        final AppLocalizations l10n = context.l10n;
        // Cooldown running: the resend button says so and is disabled.
        final Finder counting = find.widgetWithText(
          AppButton,
          l10n.authResendCooldown(PersianNumbers.digits(60)),
        );
        expect(counting, findsOneWidget);
        expect(tester.widget<AppButton>(counting).onPressed, isNull);

        // Drive all 60 seconds to zero (the visible counter is local).
        final OtpController otp = container.read(otpProvider.notifier);
        for (int i = 0; i < otpResendCooldownSeconds; i++) {
          otp.tick();
        }
        await tester.pump();

        final Finder resend = find.widgetWithText(AppButton, l10n.authResend);
        expect(resend, findsOneWidget);
        expect(tester.widget<AppButton>(resend).onPressed, isNotNull);
        expect(container.read(otpProvider).cooldownSeconds, 0);
        expect(container.read(otpProvider).canResend, isTrue);
      } finally {
        container.dispose();
      }
    });

    testWidgets('tapping Google shows the calm not-configured notice', (
      WidgetTester tester,
    ) async {
      await pumpAuthRoute(
        tester,
        AppRoutes.authWelcome,
        fakeRepo: fakeRepo,
        tokens: tokens,
      );

      final BuildContext context = tester.element(find.byType(WelcomeScreen));
      final AppLocalizations l10n = context.l10n;
      // No notice before any attempt.
      expect(find.byKey(const ValueKey<String>('social-notice')), findsNothing);

      await tester.tap(find.widgetWithText(AppButton, l10n.authGoogle));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Quiet info line, never an error box and never a network call.
      expect(
        find.byKey(const ValueKey<String>('social-notice')),
        findsOneWidget,
      );
      expect(
        find.text(l10n.authErrorSocialNotConfigured(l10n.authGoogle)),
        findsOneWidget,
      );
      expect(fakeRepo.count('socialLogin'), 0);
    });
  });
}
