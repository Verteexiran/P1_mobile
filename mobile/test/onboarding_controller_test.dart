import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/features/onboarding/onboarding_controller.dart';
import 'package:test_p1/features/onboarding/onboarding_store.dart';
import 'package:test_p1/features/profile/profile_repository.dart';
import 'package:test_p1/features/profile/profile_validators.dart';

import 'fake_profile_repository.dart';

/// The flow wired to scripted fakes: a recording profile repository and
/// an in-memory completion flag.
ProviderContainer createOnboardingContainer({
  FakeProfileRepository? repository,
  InMemoryOnboardingStore? store,
}) {
  return ProviderContainer.test(
    overrides: <Override>[
      profileRepositoryProvider.overrideWithValue(
        repository ?? FakeProfileRepository(),
      ),
      onboardingStoreProvider.overrideWithValue(
        store ?? InMemoryOnboardingStore(),
      ),
    ],
  );
}

void main() {
  group('onboarding steps', () {
    test('walks the five contract steps forward and back, with guards', () {
      final ProviderContainer container = createOnboardingContainer();
      addTearDown(container.dispose);
      final OnboardingController controller = container.read(
        onboardingProvider.notifier,
      );

      expect(controller.step, 0);
      expect(controller.answerCurrent('Salar'), isTrue);
      controller.next();
      expect(controller.step, 1);
      controller.next();
      controller.next();
      controller.next();
      expect(controller.step, OnboardingController.stepCount - 1);
      // The last step is a hard stop: there is nowhere to go next.
      controller.next();
      expect(controller.step, OnboardingController.stepCount - 1);

      controller.back();
      expect(controller.step, 3);
      controller.back();
      controller.back();
      controller.back();
      expect(controller.step, 0);
      // And never below the first question.
      controller.back();
      expect(controller.step, 0);
    });

    test('skipping records nothing and empty answers stay unset', () {
      final ProviderContainer container = createOnboardingContainer();
      addTearDown(container.dispose);
      final OnboardingController controller = container.read(
        onboardingProvider.notifier,
      );

      controller.skip();
      controller.skip();
      expect(controller.step, 2);
      // A skipped step never gains a key - absent is not null here.
      expect(controller.answers.containsKey(0), isFalse);
      expect(controller.answers.containsKey(1), isFalse);

      // An explicitly empty answer is accepted but stored as "unset".
      expect(controller.answerCurrent(''), isTrue);
      expect(controller.answers[2], isNull);
    });

    test('bad answers are rejected and surface a validation error', () {
      final ProviderContainer container = createOnboardingContainer();
      addTearDown(container.dispose);
      final OnboardingController controller = container.read(
        onboardingProvider.notifier,
      );

      expect(controller.answerCurrent('Salar'), isTrue);
      controller.next();

      expect(controller.answerCurrent('200'), isFalse);
      expect(
        container.read(onboardingProvider).error,
        ProfileValidationError.ageOutOfRange,
      );
      // The bad answer is not recorded, and the step does not move.
      expect(controller.answers.containsKey(1), isFalse);
      expect(controller.step, 1);

      // A fixed answer clears the error again.
      expect(controller.answerCurrent('30'), isTrue);
      expect(container.read(onboardingProvider).error, isNull);
      expect(controller.answers[1], '30');
    });

    test('an unknown gender never passes validation', () {
      final ProviderContainer container = createOnboardingContainer();
      addTearDown(container.dispose);
      final OnboardingController controller = container.read(
        onboardingProvider.notifier,
      );

      controller.next();
      controller.next(); // step 2: gender
      expect(controller.answerCurrent('robot'), isFalse);
      expect(
        container.read(onboardingProvider).error,
        ProfileValidationError.genderInvalid,
      );
      // 'other' is no longer a valid choice.
      expect(controller.answerCurrent('other'), isFalse);
      expect(
        container.read(onboardingProvider).error,
        ProfileValidationError.genderInvalid,
      );
      expect(controller.answers[2], isNull);
    });
  });

  group('partial PATCH', () {
    test('only answered fields travel; units ride with their values', () async {
      final FakeProfileRepository repository = FakeProfileRepository();
      final InMemoryOnboardingStore store = InMemoryOnboardingStore();
      final ProviderContainer container = createOnboardingContainer(
        repository: repository,
        store: store,
      );
      addTearDown(container.dispose);
      final OnboardingController controller = container.read(
        onboardingProvider.notifier,
      );

      expect(controller.answerCurrent('Salar'), isTrue); // name
      controller.next();
      controller.skip(); // age: not answered, must not appear
      expect(controller.answerCurrent('female'), isTrue); // gender
      controller.next();
      controller.setUnit(3, 'in');
      expect(controller.answerCurrent('60'), isTrue); // height, in range
      controller.next();
      expect(controller.answerCurrent('150'), isTrue); // weight, kg

      expect(await controller.finish(), isTrue);

      expect(repository.updates, hasLength(1));
      final Map<String, Object?> body = repository.updates.single;
      expect(
        body.keys,
        unorderedEquals(<String>[
          'name',
          'gender',
          'height',
          'height_unit',
          'weight',
          'weight_unit',
        ]),
      );
      expect(body['name'], 'Salar');
      expect(body['gender'], 'female');
      expect(body['height'], 60.0);
      expect(body['height_unit'], 'in');
      expect(body['weight'], 150.0);
      expect(body['weight_unit'], 'kg');
      // Identity never travels, and the skipped age is absent - not null.
      expect(body.containsKey('user_id'), isFalse);
      expect(body.containsKey('age'), isFalse);

      expect(
        container.read(onboardingProvider).status,
        OnboardingStatus.completed,
      );
      expect(await store.isCompleted(), isTrue);
    });

    test('finishing with nothing answered sends no request at all', () async {
      final FakeProfileRepository repository = FakeProfileRepository();
      final InMemoryOnboardingStore store = InMemoryOnboardingStore();
      final ProviderContainer container = createOnboardingContainer(
        repository: repository,
        store: store,
      );
      addTearDown(container.dispose);
      final OnboardingController controller = container.read(
        onboardingProvider.notifier,
      );

      expect(await controller.finish(), isTrue);
      expect(repository.updates, isEmpty);
      expect(repository.getCalls, 0);
      expect(
        container.read(onboardingProvider).status,
        OnboardingStatus.completed,
      );
      expect(await store.isCompleted(), isTrue);
    });

    test('Persian digits are stored and sent as Latin', () async {
      final FakeProfileRepository repository = FakeProfileRepository();
      final ProviderContainer container = createOnboardingContainer(
        repository: repository,
      );
      addTearDown(container.dispose);
      final OnboardingController controller = container.read(
        onboardingProvider.notifier,
      );

      controller.next(); // step 1: age
      expect(controller.answerCurrent('۳۰'), isTrue);
      expect(controller.answers[1], '30');

      expect(await controller.finish(), isTrue);
      expect(repository.updates.single['age'], 30);
    });

    test('the chosen unit decides the accepted range', () {
      final ProviderContainer container = createOnboardingContainer();
      addTearDown(container.dispose);
      final OnboardingController controller = container.read(
        onboardingProvider.notifier,
      );

      // Drive to the height step.
      controller.next();
      controller.next();
      controller.next();
      expect(controller.step, 3);

      // The default unit (cm) accepts what inches reject and vice versa.
      expect(controller.answerCurrent('50'), isTrue); // cm: 30-300
      controller.setUnit(3, 'in');
      expect(controller.answerCurrent('10'), isFalse); // in: 12-120
      expect(
        container.read(onboardingProvider).error,
        ProfileValidationError.heightOutOfRange,
      );
      controller.setUnit(3, 'cm');
      expect(controller.answerCurrent('10'), isFalse); // cm: 30-300
      expect(controller.units[3], 'cm');
    });

    test('a failed PATCH keeps the flow open with a failure', () async {
      final FakeProfileRepository repository = FakeProfileRepository()
        ..updateFailure = const NetworkFailure();
      final InMemoryOnboardingStore store = InMemoryOnboardingStore();
      final ProviderContainer container = createOnboardingContainer(
        repository: repository,
        store: store,
      );
      addTearDown(container.dispose);
      final OnboardingController controller = container.read(
        onboardingProvider.notifier,
      );

      expect(controller.answerCurrent('Salar'), isTrue);
      expect(await controller.finish(), isFalse);

      expect(
        container.read(onboardingProvider).status,
        OnboardingStatus.collecting,
      );
      expect(container.read(onboardingProvider).failure, isNotNull);
      // The local flag waits for the server: no success, no flag.
      expect(await store.isCompleted(), isFalse);

      // Retrying against a healthy server completes the flow.
      repository.updateFailure = null;
      expect(await controller.finish(), isTrue);
      expect(await store.isCompleted(), isTrue);
    });

    test(
      'submitCurrent on the last step ends the flow with the PATCH',
      () async {
        final FakeProfileRepository repository = FakeProfileRepository();
        final ProviderContainer container = createOnboardingContainer(
          repository: repository,
        );
        addTearDown(container.dispose);
        final OnboardingController controller = container.read(
          onboardingProvider.notifier,
        );

        controller.skip();
        controller.skip();
        controller.skip();
        controller.skip(); // now on the last step
        expect(controller.step, OnboardingController.stepCount - 1);

        expect(await controller.submitCurrent('72.5'), isTrue);
        expect(
          container.read(onboardingProvider).status,
          OnboardingStatus.completed,
        );
        expect(repository.updates.single['weight'], 72.5);
        expect(repository.updates.single['weight_unit'], 'kg');
      },
    );
  });
}
