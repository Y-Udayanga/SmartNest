// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/about/data/models/support_request_model.dart';
import 'package:smartnest/features/settings/data/models/settings_model.dart';
import 'package:smartnest/features/settings/domain/settings_security.dart';

void main() {
  group('Settings and support requests security access control', () {
    const nurseryId = 'nursery_1';

    const userA = VerifiedCaller(
      uid: 'user_a',
      role: 'parent',
      nurseryId: nurseryId,
    );

    const userB = VerifiedCaller(
      uid: 'user_b',
      role: 'parent',
      nurseryId: nurseryId,
    );

    const adminA = VerifiedCaller(
      uid: 'admin_a',
      role: 'admin',
      nurseryId: nurseryId,
    );

    test('enforces strict user isolation on settings writes and reads', () {
      const validSettings = SettingsModel(
        userId: 'user_a',
        locale: AppLocale.sinhala,
        themePreference: AppThemePreference.dark,
      );

      // User A writing settings for User B -> denied
      expect(
        () => SettingsSecurityValidator.validateSettingsWrite(
          caller: userA,
          targetUid: userB.uid,
          settings: validSettings,
        ),
        throwsA(
          isA<SettingsAccessDenied>().having(
            (e) => e.message,
            'message',
            contains('User isolation violation'),
          ),
        ),
      );

      // User A reading settings for User B -> denied
      expect(
        () => SettingsSecurityValidator.validateSettingsRead(
          caller: userA,
          targetUid: userB.uid,
        ),
        throwsA(
          isA<SettingsAccessDenied>().having(
            (e) => e.message,
            'message',
            contains('User isolation violation'),
          ),
        ),
      );

      // User A writing and reading own settings -> allowed
      expect(
        () => SettingsSecurityValidator.validateSettingsWrite(
          caller: userA,
          targetUid: userA.uid,
          settings: validSettings,
        ),
        returnsNormally,
      );

      expect(
        () => SettingsSecurityValidator.validateSettingsRead(
          caller: userA,
          targetUid: userA.uid,
        ),
        returnsNormally,
      );
    });

    test('validates text scale factor bounds', () {
      const tooSmall = SettingsModel(userId: 'user_a', textScaleFactor: 0.5);

      expect(
        () => SettingsSecurityValidator.validateSettingsWrite(
          caller: userA,
          targetUid: userA.uid,
          settings: tooSmall,
        ),
        throwsA(isA<InvalidSettingsException>()),
      );

      const tooLarge = SettingsModel(userId: 'user_a', textScaleFactor: 2.5);

      expect(
        () => SettingsSecurityValidator.validateSettingsWrite(
          caller: userA,
          targetUid: userA.uid,
          settings: tooLarge,
        ),
        throwsA(isA<InvalidSettingsException>()),
      );
    });

    test('preserves supported locales and defaults to English', () {
      expect(AppLocale.fromString('sinhala'), equals(AppLocale.sinhala));
      expect(AppLocale.fromString('si'), equals(AppLocale.sinhala));
      expect(AppLocale.fromString('tamil'), equals(AppLocale.tamil));
      expect(AppLocale.fromString('ta'), equals(AppLocale.tamil));
      expect(AppLocale.fromString('unknown_lang'), equals(AppLocale.english));
    });

    test(
      'rejects support ticket submission by wrong owner or wrong nursery',
      () {
        final ticketWrongOwner = SupportRequestModel(
          id: 'sup_1',
          nurseryId: nurseryId,
          userId: 'forged_user',
          userName: 'Tester',
          email: 'test@example.com',
          category: SupportCategory.account,
          subject: 'Login problem',
          message: 'Cannot log in',
          createdAt: DateTime.now(),
        );

        expect(
          () => SupportSecurityValidator.validateSubmitRequest(
            caller: userA,
            request: ticketWrongOwner,
          ),
          throwsA(
            isA<SupportAccessDenied>().having(
              (e) => e.message,
              'message',
              contains('ownerUid must match'),
            ),
          ),
        );

        final ticketWrongNursery = ticketWrongOwner.copyWith(
          nurseryId: 'nursery_other',
        );

        expect(
          () => SupportSecurityValidator.validateSubmitRequest(
            caller: userA,
            request: ticketWrongNursery,
          ),
          throwsA(
            isA<SupportAccessDenied>().having(
              (e) => e.message,
              'message',
              contains('different nursery'),
            ),
          ),
        );
      },
    );

    test('rejects unsafe script input and enforces input length limits', () {
      final xssTicket = SupportRequestModel(
        id: 'sup_xss',
        nurseryId: nurseryId,
        userId: userA.uid,
        userName: 'Hacker',
        email: 'hacker@example.com',
        category: SupportCategory.technical,
        subject: 'Issue with <script>alert("hack")</script>',
        message: 'Normal message',
        createdAt: DateTime.now(),
      );

      expect(
        () => SupportSecurityValidator.validateSubmitRequest(
          caller: userA,
          request: xssTicket,
        ),
        throwsA(
          isA<InvalidSupportRequestException>().having(
            (e) => e.message,
            'message',
            contains('unsafe script or iframe tags'),
          ),
        ),
      );

      final overLengthSubject = SupportRequestModel(
        id: 'sup_len',
        nurseryId: nurseryId,
        userId: userA.uid,
        userName: 'User',
        email: 'user@example.com',
        category: SupportCategory.feedback,
        subject: 'X' * 151,
        message: 'Valid message body',
        createdAt: DateTime.now(),
      );

      expect(
        () => SupportSecurityValidator.validateSubmitRequest(
          caller: userA,
          request: overLengthSubject,
        ),
        throwsA(
          isA<InvalidSupportRequestException>().having(
            (e) => e.message,
            'message',
            contains('subject cannot exceed 150'),
          ),
        ),
      );
    });

    test('enforces support ticket read access isolation', () {
      final ticket = SupportRequestModel(
        id: 'sup_priv',
        nurseryId: nurseryId,
        userId: userA.uid,
        userName: 'Alice',
        email: 'alice@example.com',
        category: SupportCategory.account,
        subject: 'Account question',
        message: 'Need help with account',
        createdAt: DateTime.now(),
      );

      // Owner can read
      expect(
        SupportSecurityValidator.canReadSupportRequest(
          caller: userA,
          request: ticket,
        ),
        isTrue,
      );

      // Nursery admin can read
      expect(
        SupportSecurityValidator.canReadSupportRequest(
          caller: adminA,
          request: ticket,
        ),
        isTrue,
      );

      // Other parent cannot read
      expect(
        SupportSecurityValidator.canReadSupportRequest(
          caller: userB,
          request: ticket,
        ),
        isFalse,
      );
    });
  });
}
