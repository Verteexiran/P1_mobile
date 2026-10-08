import 'package:flutter_test/flutter_test.dart';

import 'package:test_p1/features/profile/profile_validators.dart';

void main() {
  group('name (contract: 1-120 non-blank)', () {
    test('empty input means "clear", not an error', () {
      expect(ProfileValidators.name(''), isNull);
      expect(ProfileValidators.name('     '), isNull);
    });

    test('accepts up to 120 characters, refuses longer', () {
      expect(ProfileValidators.name('Salar'), isNull);
      expect(ProfileValidators.name('x' * 120), isNull);
      expect(
        ProfileValidators.name('x' * 121),
        ProfileValidationError.nameTooLong,
      );
    });
  });

  group('age (contract: 0-130)', () {
    test('reads Persian digits and parses them back to Latin', () {
      expect(ProfileValidators.age('۳۰'), isNull);
      expect(ProfileValidators.parseAge('۳۰'), 30);
      expect(ProfileValidators.parseAge('٧'), 7); // Arabic-Indic keyboard
    });

    test('accepts the range ends and refuses outside it', () {
      expect(ProfileValidators.age('0'), isNull);
      expect(ProfileValidators.age('130'), isNull);
      expect(
        ProfileValidators.age('131'),
        ProfileValidationError.ageOutOfRange,
      );
      expect(ProfileValidators.age('-1'), ProfileValidationError.ageOutOfRange);
    });

    test('non-numeric input is its own error', () {
      expect(
        ProfileValidators.age('abc'),
        ProfileValidationError.ageNotANumber,
      );
      expect(ProfileValidators.age(''), isNull); // clearing stays allowed
    });
  });

  group('height (contract: per unit)', () {
    test('cm: 30-300', () {
      expect(ProfileValidators.height('30', unit: 'cm'), isNull);
      expect(ProfileValidators.height('300', unit: 'cm'), isNull);
      expect(
        ProfileValidators.height('29.9', unit: 'cm'),
        ProfileValidationError.heightOutOfRange,
      );
      expect(
        ProfileValidators.height('300.1', unit: 'cm'),
        ProfileValidationError.heightOutOfRange,
      );
    });

    test('m: 0.3-3.0', () {
      expect(ProfileValidators.height('0.3', unit: 'm'), isNull);
      expect(ProfileValidators.height('3.0', unit: 'm'), isNull);
      expect(
        ProfileValidators.height('0.2', unit: 'm'),
        ProfileValidationError.heightOutOfRange,
      );
    });

    test('in: 12-120', () {
      expect(ProfileValidators.height('12', unit: 'in'), isNull);
      expect(ProfileValidators.height('120', unit: 'in'), isNull);
      expect(
        ProfileValidators.height('11', unit: 'in'),
        ProfileValidationError.heightOutOfRange,
      );
    });

    test('an unknown unit never validates (the value must not travel)', () {
      expect(
        ProfileValidators.height('100', unit: 'ft'),
        ProfileValidationError.heightOutOfRange,
      );
    });

    test('Persian decimal input validates and parses', () {
      expect(ProfileValidators.height('۱۷۵.۵', unit: 'cm'), isNull);
      expect(ProfileValidators.parseMeasurement('۱۷۵.۵'), 175.5);
    });

    test('empty input means "clear", not an error', () {
      expect(ProfileValidators.height('', unit: 'cm'), isNull);
      expect(ProfileValidators.parseMeasurement(''), isNull);
    });
  });

  group('weight (contract: per unit)', () {
    test('kg: 1-500', () {
      expect(ProfileValidators.weight('1', unit: 'kg'), isNull);
      expect(ProfileValidators.weight('500', unit: 'kg'), isNull);
      expect(
        ProfileValidators.weight('0.9', unit: 'kg'),
        ProfileValidationError.weightOutOfRange,
      );
    });

    test('lb: 2-1100', () {
      expect(ProfileValidators.weight('2', unit: 'lb'), isNull);
      expect(ProfileValidators.weight('1100', unit: 'lb'), isNull);
      expect(
        ProfileValidators.weight('1.5', unit: 'lb'),
        ProfileValidationError.weightOutOfRange,
      );
    });

    test('non-numeric input is its own error', () {
      expect(
        ProfileValidators.weight('heavy', unit: 'kg'),
        ProfileValidationError.weightNotANumber,
      );
    });
  });

  group('gender (contract: open enum of four values)', () {
    test('exactly the four contract values, in contract order', () {
      expect(ProfileValidators.genders, <String>[
        'female',
        'male',
        'other',
        'prefer_not_to_say',
      ]);
    });
  });
}
