import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:test_p1/core/errors/app_failure.dart';
import 'package:test_p1/core/network/profile_dtos.dart';
import 'package:test_p1/features/profile/profile_controller.dart';
import 'package:test_p1/features/profile/profile_repository.dart';

import 'fake_profile_repository.dart';

/// The Profile tab wired to a recording repository.
ProviderContainer createProfileContainer(FakeProfileRepository repository) {
  return ProviderContainer.test(
    overrides: <Override>[
      profileRepositoryProvider.overrideWithValue(repository),
    ],
  );
}

/// A fully populated profile for diff tests.
ProfileDto fullProfile() => makeProfile(
  name: 'Salar',
  age: 30,
  gender: 'female',
  height: 175,
  heightUnit: 'cm',
  weight: 70,
  weightUnit: 'kg',
);

void main() {
  group('ProfileController.buildDiff', () {
    test('identical values produce an empty diff', () {
      final Map<String, Object?> diff = ProfileController.buildDiff(
        fullProfile(),
        name: 'Salar',
        age: 30,
        gender: 'female',
        height: 175,
        heightUnit: 'cm',
        weight: 70,
        weightUnit: 'kg',
      );
      expect(diff, isEmpty);
    });

    test('one changed field travels alone', () {
      final Map<String, Object?> diff = ProfileController.buildDiff(
        fullProfile(),
        name: 'Ali',
        age: 30,
        gender: 'female',
        height: 175,
        heightUnit: 'cm',
        weight: 70,
        weightUnit: 'kg',
      );
      expect(diff, <String, Object?>{'name': 'Ali'});
    });

    test('clearing a populated field sends explicit nulls', () {
      final Map<String, Object?> diff = ProfileController.buildDiff(
        fullProfile(),
        name: null,
        age: 30,
        gender: 'female',
        height: null,
        heightUnit: 'cm',
        weight: null,
        weightUnit: 'kg',
      );
      expect(diff, <String, Object?>{
        'name': null,
        'height': null,
        'height_unit': null,
        'weight': null,
        'weight_unit': null,
      });
    });

    test('a measurement change carries its unit as a pair', () {
      final Map<String, Object?> diff = ProfileController.buildDiff(
        fullProfile(),
        name: 'Salar',
        age: 30,
        gender: 'female',
        height: 60,
        heightUnit: 'in',
        weight: 154,
        weightUnit: 'lb',
      );
      expect(diff, <String, Object?>{
        'height': 60,
        'height_unit': 'in',
        'weight': 154,
        'weight_unit': 'lb',
      });
    });

    test('clearing a field that was never set adds nothing', () {
      final ProfileDto empty = makeProfile();
      final Map<String, Object?> diff = ProfileController.buildDiff(
        empty,
        name: null,
        age: null,
        gender: null,
        height: null,
        heightUnit: 'cm',
        weight: null,
        weightUnit: 'kg',
      );
      expect(diff, isEmpty);
    });

    test('no diff ever carries identity', () {
      final Map<String, Object?> diff = ProfileController.buildDiff(
        fullProfile(),
        name: 'Ali',
        age: 31,
        gender: 'male',
        height: 176,
        heightUnit: 'cm',
        weight: 71,
        weightUnit: 'kg',
      );
      expect(diff.keys, isNot(contains('user_id')));
      expect(diff.keys, isNot(contains('userId')));
    });
  });

  group('ProfileController flows', () {
    test('load fills the state from GET /profile', () async {
      final FakeProfileRepository repository = FakeProfileRepository(
        initial: fullProfile(),
      );
      final ProviderContainer container = createProfileContainer(repository);
      addTearDown(container.dispose);
      final ProfileController controller = container.read(
        profileControllerProvider.notifier,
      );

      await controller.load();

      final ProfileState state = container.read(profileControllerProvider);
      expect(state.status, ProfileStatus.loaded);
      expect(state.profile?.name, 'Salar');
      expect(repository.getCalls, 1);
    });

    test('load failure surfaces a failure and keeps profile null', () async {
      final FakeProfileRepository repository = FakeProfileRepository()
        ..getFailure = const NetworkFailure();
      final ProviderContainer container = createProfileContainer(repository);
      addTearDown(container.dispose);
      final ProfileController controller = container.read(
        profileControllerProvider.notifier,
      );

      await controller.load();

      final ProfileState state = container.read(profileControllerProvider);
      expect(state.status, ProfileStatus.loaded);
      expect(state.failure, isA<NetworkFailure>());
      expect(state.profile, isNull);
    });

    test('save sends only the diff and adopts the server profile', () async {
      final FakeProfileRepository repository = FakeProfileRepository(
        initial: fullProfile(),
      );
      final ProviderContainer container = createProfileContainer(repository);
      addTearDown(container.dispose);
      final ProfileController controller = container.read(
        profileControllerProvider.notifier,
      );
      await controller.load();

      final bool ok = await controller.save(
        name: 'Ali',
        age: 30,
        gender: 'female',
        height: 175,
        heightUnit: 'cm',
        weight: 70,
        weightUnit: 'kg',
      );

      expect(ok, isTrue);
      expect(repository.updates, hasLength(1));
      expect(repository.updates.single, <String, Object?>{'name': 'Ali'});
      final ProfileState state = container.read(profileControllerProvider);
      expect(state.status, ProfileStatus.loaded);
      expect(state.failure, isNull);
      expect(state.profile?.name, 'Ali');
    });

    test('save with nothing changed sends no request', () async {
      final FakeProfileRepository repository = FakeProfileRepository(
        initial: fullProfile(),
      );
      final ProviderContainer container = createProfileContainer(repository);
      addTearDown(container.dispose);
      final ProfileController controller = container.read(
        profileControllerProvider.notifier,
      );
      await controller.load();

      final bool ok = await controller.save(
        name: 'Salar',
        age: 30,
        gender: 'female',
        height: 175,
        heightUnit: 'cm',
        weight: 70,
        weightUnit: 'kg',
      );

      expect(ok, isTrue);
      expect(repository.updates, isEmpty);
    });

    test('a failed save returns false and keeps the old profile', () async {
      final FakeProfileRepository repository = FakeProfileRepository(
        initial: fullProfile(),
      )..updateFailure = const NetworkFailure();
      final ProviderContainer container = createProfileContainer(repository);
      addTearDown(container.dispose);
      final ProfileController controller = container.read(
        profileControllerProvider.notifier,
      );
      await controller.load();

      final bool ok = await controller.save(
        name: 'Ali',
        age: 30,
        gender: 'female',
        height: 175,
        heightUnit: 'cm',
        weight: 70,
        weightUnit: 'kg',
      );

      expect(ok, isFalse);
      final ProfileState state = container.read(profileControllerProvider);
      expect(state.status, ProfileStatus.loaded);
      expect(state.failure, isA<NetworkFailure>());
      expect(state.profile?.name, 'Salar');
    });

    test('clearing height travels both halves as null', () async {
      final FakeProfileRepository repository = FakeProfileRepository(
        initial: fullProfile(),
      );
      final ProviderContainer container = createProfileContainer(repository);
      addTearDown(container.dispose);
      final ProfileController controller = container.read(
        profileControllerProvider.notifier,
      );
      await controller.load();

      final bool ok = await controller.save(
        name: 'Salar',
        age: 30,
        gender: 'female',
        height: null,
        heightUnit: 'cm',
        weight: 70,
        weightUnit: 'kg',
      );

      expect(ok, isTrue);
      expect(repository.updates.single, <String, Object?>{
        'height': null,
        'height_unit': null,
      });
      final ProfileDto? saved = container
          .read(profileControllerProvider)
          .profile;
      expect(saved?.height, isNull);
      expect(saved?.heightUnit, isNull);
    });
  });
}
