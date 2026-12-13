import 'package:flutter_test/flutter_test.dart';
import 'package:revive/core/utils/validators.dart';
import 'package:revive/features/assessment/presentation/widgets/assessment_inputs.dart'
    show validateTechnicalGuard;

void main() {
  group('email', () {
    test('valid', () => expect(validateEmail(' Sara@Example.com '), isNull));
    test('invalid', () {
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('nope'), isNotNull);
      expect(validateEmail('a@b'), isNotNull);
    });
  });

  group('full name (2–100)', () {
    test('bounds', () {
      expect(validateFullName('A'), isNotNull);
      expect(validateFullName('Al'), isNull);
      expect(validateFullName('x' * 100), isNull);
      expect(validateFullName('x' * 101), isNotNull);
    });
  });

  group('age (18–60)', () {
    test('bounds', () {
      expect(validateAge('17'), isNotNull);
      expect(validateAge('18'), isNull);
      expect(validateAge('60'), isNull);
      expect(validateAge('61'), isNotNull);
      expect(validateAge(''), isNotNull);
      expect(validateAge('abc'), isNotNull);
    });
  });

  group('password (8–64, letter + digit)', () {
    test('rules', () {
      expect(validatePassword('Passw0rd'), isNull);
      expect(validatePassword('short1A'), isNotNull); // 7 chars
      expect(validatePassword('onlyletters'), isNotNull);
      expect(validatePassword('12345678'), isNotNull);
      expect(validatePassword('a1' * 33), isNotNull); // 66 chars
    });
  });

  group('technical guard (depression_score / physical_activity)', () {
    test('0–10', () {
      expect(validateTechnicalGuard(null), isNotNull);
      expect(validateTechnicalGuard(-1), isNotNull);
      expect(validateTechnicalGuard(0), isNull);
      expect(validateTechnicalGuard(10), isNull);
      expect(validateTechnicalGuard(10.1), isNotNull);
    });
  });
}