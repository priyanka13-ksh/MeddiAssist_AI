import 'package:flutter_test/flutter_test.dart';
import 'package:medvision_ai/core/utils/validators.dart';

void main() {
  group('Validators.name', () {
    test('rejects empty, short, long, or numeric/symbol-only names', () {
      expect(Validators.name(null), isNotNull);
      expect(Validators.name(''), isNotNull);
      expect(Validators.name('   '), isNotNull);
      expect(Validators.name('A'), isNotNull);
      expect(Validators.name('12345'), isNotNull);
      expect(Validators.name('Priya@123'), isNotNull);
      expect(Validators.name('...'), isNotNull);
      expect(Validators.name('A' * 51), isNotNull);
    });

    test('accepts valid full names', () {
      expect(Validators.name('Priya Sharma'), isNull);
      expect(Validators.name("Mary-Jane O'Connor"), isNull);
      expect(Validators.name('Dr. A. Patel'), isNull);
    });
  });

  group('Validators.email', () {
    test('rejects invalid email formats', () {
      expect(Validators.email(null), isNotNull);
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('   '), isNotNull);
      expect(Validators.email('invalid'), isNotNull);
      expect(Validators.email('a@b'), isNotNull);
      expect(Validators.email('a@b.c'), isNotNull);
      expect(Validators.email('user name@example.com'), isNotNull);
      expect(Validators.email('@example.com'), isNotNull);
      expect(Validators.email('user@.com'), isNotNull);
    });

    test('accepts valid email addresses', () {
      expect(Validators.email('user@example.com'), isNull);
      expect(Validators.email('  priya.k@iite.indusuni.ac.in  '), isNull);
      expect(Validators.email('first_last+tag@sub.domain.co'), isNull);
    });
  });

  group('Validators.loginPassword', () {
    test('rejects empty, whitespace-only, or too short passwords', () {
      expect(Validators.loginPassword(null), isNotNull);
      expect(Validators.loginPassword(''), isNotNull);
      expect(Validators.loginPassword('      '), isNotNull);
      expect(Validators.loginPassword('12345'), isNotNull);
    });

    test('accepts valid login passwords >= 6 chars', () {
      expect(Validators.loginPassword('123456'), isNull);
      expect(Validators.loginPassword('StrongPass1!'), isNull);
    });
  });

  group('Validators.registerPassword', () {
    test('enforces length, case, digit, special char, and no spaces', () {
      expect(Validators.registerPassword(null), isNotNull);
      expect(Validators.registerPassword(''), isNotNull);
      expect(Validators.registerPassword('Ab1!def'), isNotNull); // < 8 chars
      expect(Validators.registerPassword('Ab1! efgh'), isNotNull); // space
      expect(Validators.registerPassword('abcdefg1!'), isNotNull); // no upper
      expect(Validators.registerPassword('ABCDEFG1!'), isNotNull); // no lower
      expect(Validators.registerPassword('Abcdefgh!'), isNotNull); // no digit
      expect(Validators.registerPassword('Abcdefg12'), isNotNull); // no special
    });

    test('accepts strong password meeting all requirements', () {
      expect(Validators.registerPassword('MedAssist@123'), isNull);
      expect(Validators.evaluatePassword('MedAssist@123').allMet, isTrue);
    });
  });

  group('Validators.confirmPassword', () {
    test('rejects empty or mismatched confirmation password', () {
      expect(Validators.confirmPassword(null, 'MedAssist@123'), isNotNull);
      expect(Validators.confirmPassword('', 'MedAssist@123'), isNotNull);
      expect(
        Validators.confirmPassword('Different@123', 'MedAssist@123'),
        isNotNull,
      );
    });

    test('accepts matching password', () {
      expect(Validators.confirmPassword('MedAssist@123', 'MedAssist@123'), isNull);
    });
  });
}
