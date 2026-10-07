import 'package:flutter_test/flutter_test.dart';
import 'package:test_p1/features/auth/auth_validators.dart';

/// The frozen contract's client-side rules (docs/api/auth.md), including
/// the Persian-digit tolerance: a value typed on a Farsi keyboard travels
/// in ASCII after normalization.
void main() {
  group('AuthValidators', () {
    group('email', () {
      test('accepts a normal address', () {
        expect(AuthValidators.email('sara@example.com'), isNull);
      });

      test('trims surrounding whitespace', () {
        expect(AuthValidators.email('  sara@example.com  '), isNull);
      });

      test('rejects emptiness', () {
        expect(AuthValidators.email(''), AuthValidationError.empty);
        expect(AuthValidators.email('   '), AuthValidationError.empty);
      });

      test('rejects malformed addresses', () {
        expect(AuthValidators.email('sara'), AuthValidationError.invalidEmail);
        expect(AuthValidators.email('sara@'), AuthValidationError.invalidEmail);
        expect(
          AuthValidators.email('sara@example'),
          AuthValidationError.invalidEmail,
        );
        expect(
          AuthValidators.email('sara @example.com'),
          AuthValidationError.invalidEmail,
        );
      });

      test('rejects over-long addresses', () {
        final String local = 'a' * 310;
        expect(
          AuthValidators.email('$local@example.com'),
          AuthValidationError.emailTooLong,
        );
      });

      test('accepts exactly 320 characters', () {
        final String local = 'a' * 308;
        final String value = '$local@example.com';
        expect(value.length, 320);
        expect(AuthValidators.email(value), isNull);
      });
    });

    group('phone', () {
      test('accepts an international number', () {
        expect(AuthValidators.phone('+989121234567'), isNull);
        expect(AuthValidators.phone('989121234567'), isNull);
      });

      test('accepts Persian digits from a Farsi keyboard', () {
        expect(AuthValidators.phone('+۹۸۹۱۲۱۲۳۴۵۶۷'), isNull);
      });

      test('rejects emptiness', () {
        expect(AuthValidators.phone(''), AuthValidationError.empty);
      });

      test('rejects malformed numbers', () {
        expect(AuthValidators.phone('abc'), AuthValidationError.invalidPhone);
        expect(AuthValidators.phone('0912'), AuthValidationError.invalidPhone);
      });

      test('rejects over-long numbers', () {
        // 33 chars: too long even though the shape is otherwise valid.
        expect(
          AuthValidators.phone('+12345678901234567890123456789012'),
          AuthValidationError.phoneTooLong,
        );
      });
    });

    group('password', () {
      test('accepts 8-128 characters', () {
        expect(AuthValidators.password('SuperSecret1'), isNull);
        expect(AuthValidators.password('12345678'), isNull);
        expect(AuthValidators.password('a' * 128), isNull);
      });

      test('rejects emptiness and short passwords', () {
        expect(AuthValidators.password(''), AuthValidationError.empty);
        expect(
          AuthValidators.password('1234567'),
          AuthValidationError.passwordTooShort,
        );
      });

      test('rejects over-long passwords', () {
        expect(
          AuthValidators.password('a' * 129),
          AuthValidationError.passwordTooLong,
        );
      });
    });

    group('code', () {
      test('accepts exactly six digits', () {
        expect(AuthValidators.code('123456'), isNull);
      });

      test('accepts Persian six-digit codes', () {
        expect(AuthValidators.code('۱۲۳۴۵۶'), isNull);
      });

      test('rejects emptiness and non-six-digit input', () {
        expect(AuthValidators.code(''), AuthValidationError.empty);
        expect(AuthValidators.code('123'), AuthValidationError.invalidCode);
        expect(AuthValidators.code('1234567'), AuthValidationError.invalidCode);
        expect(AuthValidators.code('12345a'), AuthValidationError.invalidCode);
      });
    });

    group('identifier', () {
      test('honours the email/phone mode', () {
        expect(
          AuthValidators.identifier('sara@example.com', isEmail: true),
          isNull,
        );
        expect(
          AuthValidators.identifier('sara@example.com', isEmail: false),
          AuthValidationError.invalidPhone,
        );
        expect(
          AuthValidators.identifier('+989121234567', isEmail: false),
          isNull,
        );
        expect(
          AuthValidators.identifier('+989121234567', isEmail: true),
          AuthValidationError.invalidEmail,
        );
      });
    });
  });
}
