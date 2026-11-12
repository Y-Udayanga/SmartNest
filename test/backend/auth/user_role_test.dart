import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/auth/data/models/user_role.dart';

void main() {
  group('UserRole RBAC and Safe Parser Tests', () {
    test('UserRole.tryParse returns corresponding enum for valid roles', () {
      expect(UserRole.tryParse('parent'), equals(UserRole.parent));
      expect(UserRole.tryParse('PARENT'), equals(UserRole.parent));
      expect(UserRole.tryParse('teacher'), equals(UserRole.teacher));
      expect(UserRole.tryParse('TEACHER'), equals(UserRole.teacher));
      expect(UserRole.tryParse('admin'), equals(UserRole.admin));
      expect(UserRole.tryParse('administrator'), equals(UserRole.admin));
      expect(UserRole.tryParse('ADMIN'), equals(UserRole.admin));
    });

    test('UserRole.tryParse NEVER defaults null, empty, or malformed strings to Parent', () {
      // Null input
      expect(UserRole.tryParse(null), isNull);

      // Empty / whitespace input
      expect(UserRole.tryParse(''), isNull);
      expect(UserRole.tryParse('   '), isNull);

      // Malformed / unverified role strings
      expect(UserRole.tryParse('superuser'), isNull);
      expect(UserRole.tryParse('guest'), isNull);
      expect(UserRole.tryParse('unknown_role'), isNull);
      expect(UserRole.tryParse('hacker'), isNull);
      expect(UserRole.tryParse('root'), isNull);
    });

    test('UserRole.isValid returns true only for recognized roles', () {
      expect(UserRole.isValid('parent'), isTrue);
      expect(UserRole.isValid('teacher'), isTrue);
      expect(UserRole.isValid('admin'), isTrue);

      expect(UserRole.isValid(''), isFalse);
      expect(UserRole.isValid(null), isFalse);
      expect(UserRole.isValid('superadmin'), isFalse);
    });

    test('UserRole.fromString uses explicit fallback and does not silently default to Parent', () {
      expect(UserRole.fromString(null), isNull);
      expect(UserRole.fromString('invalid'), isNull);
      expect(
        UserRole.fromString('invalid', fallback: UserRole.teacher),
        equals(UserRole.teacher),
      );
      expect(
        UserRole.fromString('parent', fallback: UserRole.teacher),
        equals(UserRole.parent),
      );
    });

    test('UserRole badge colors and backgrounds are accessible', () {
      for (final role in UserRole.values) {
        expect(role.badgeColor, isNotNull);
        expect(role.badgeBackground, isNotNull);
        expect(role.label.isNotEmpty, isTrue);
        expect(role.id.isNotEmpty, isTrue);
      }
    });
  });
}

