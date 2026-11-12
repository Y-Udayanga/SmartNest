// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/about/data/models/support_request_model.dart';
import 'package:smartnest/features/about/data/repositories/firestore_support_repository.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart';
import 'package:smartnest/features/settings/data/models/settings_model.dart';
import 'package:smartnest/features/settings/data/repositories/firestore_settings_repository.dart';
import 'package:smartnest/features/settings/domain/settings_security.dart';

import 'support/memory_settings_security.dart';

void main() {
  group('FirestoreSettingsRepository and FirestoreSupportRepository live implementation', () {
    const nurseryId = 'nursery_1';

    late MemorySettingsStore settingsStore;
    late MemorySupportStore supportStore;

    Map<String, dynamic>? activeClaims;

    Future<Map<String, dynamic>?> readActiveClaims() async => activeClaims;

    FirestoreSettingsRepository createSettingsRepo() {
      return FirestoreSettingsRepository(
        session: AuthClaimsCallerSession(readActiveClaims),
        store: settingsStore,
      );
    }

    FirestoreSupportRepository createSupportRepo() {
      return FirestoreSupportRepository(
        session: AuthClaimsCallerSession(readActiveClaims),
        store: supportStore,
      );
    }

    setUp(() {
      settingsStore = MemorySettingsStore();
      supportStore = MemorySupportStore();
    });

    test('getSettings returns default English configuration when document is empty',
        () async {
      activeClaims = {
        'uid': 'user_1',
        'role': 'parent',
        'nurseryId': nurseryId,
      };

      final repo = createSettingsRepo();
      final settings = await repo.getSettings();

      expect(settings.userId, equals('user_1'));
      expect(settings.locale, equals(AppLocale.english));
      expect(settings.themePreference, equals(AppThemePreference.system));
      expect(settings.textScaleFactor, equals(1.0));
      expect(settings.reducedMotion, isFalse);
    });

    test('updates non-sensitive user settings and persists them', () async {
      activeClaims = {
        'uid': 'user_1',
        'role': 'parent',
        'nurseryId': nurseryId,
      };

      final repo = createSettingsRepo();
      final updated = await repo.updateSettings(
        const SettingsModel(
          userId: 'user_1',
          locale: AppLocale.sinhala,
          themePreference: AppThemePreference.dark,
          reducedMotion: true,
          textScaleFactor: 1.25,
        ),
      );

      expect(updated.locale, equals(AppLocale.sinhala));
      expect(updated.themePreference, equals(AppThemePreference.dark));
      expect(updated.reducedMotion, isTrue);
      expect(updated.textScaleFactor, equals(1.25));

      final fetched = await repo.getSettings();
      expect(fetched.locale, equals(AppLocale.sinhala));
      expect(fetched.themePreference, equals(AppThemePreference.dark));
    });

    test('resets settings to defaults', () async {
      activeClaims = {
        'uid': 'user_1',
        'role': 'parent',
        'nurseryId': nurseryId,
      };

      final repo = createSettingsRepo();
      await repo.updateSettings(
        const SettingsModel(
          userId: 'user_1',
          locale: AppLocale.tamil,
          themePreference: AppThemePreference.light,
        ),
      );

      final reset = await repo.resetToDefaults();
      expect(reset.locale, equals(AppLocale.english));
      expect(reset.themePreference, equals(AppThemePreference.system));
    });

    test('submits support ticket with sanitized inputs and decoupled email delivery',
        () async {
      activeClaims = {
        'uid': 'user_1',
        'role': 'parent',
        'nurseryId': nurseryId,
      };

      final repo = createSupportRepo();
      final ticket = await repo.submitRequest(
        subject: 'General Question',
        message: 'Could you please check my child classroom assignment?',
        category: SupportCategory.technical,
        userName: 'Parent One',
        email: 'parent1@example.com',
      );

      expect(ticket.ownerUid, equals('user_1'));
      expect(ticket.nurseryId, equals(nurseryId));
      expect(ticket.status, equals(SupportStatus.submitted));
      expect(ticket.deliveryStatus, equals('persisted_no_email_dispatch'));
    });

    test('getMyRequests returns only caller requests and getRequestById enforces isolation',
        () async {
      // User 1 submits a request
      activeClaims = {
        'uid': 'user_1',
        'role': 'parent',
        'nurseryId': nurseryId,
      };
      final repo1 = createSupportRepo();
      final ticket1 = await repo1.submitRequest(
        subject: 'User 1 Issue',
        message: 'Details for user 1',
        category: SupportCategory.account,
        userName: 'User 1',
        email: 'user1@example.com',
      );

      // User 2 submits a request
      activeClaims = {
        'uid': 'user_2',
        'role': 'parent',
        'nurseryId': nurseryId,
      };
      final repo2 = createSupportRepo();
      await repo2.submitRequest(
        subject: 'User 2 Issue',
        message: 'Details for user 2',
        category: SupportCategory.account,
        userName: 'User 2',
        email: 'user2@example.com',
      );

      // User 2 queries my requests
      final user2Requests = await repo2.getMyRequests();
      expect(user2Requests.length, equals(1));
      expect(user2Requests.first.subject, equals('User 2 Issue'));

      // User 2 tries to fetch User 1's request by ID -> denied
      expect(
        () => repo2.getRequestById(ticket1.id),
        throwsA(isA<SupportAccessDenied>()),
      );

      // Admin queries User 1's request -> allowed
      activeClaims = {
        'uid': 'admin_1',
        'role': 'admin',
        'nurseryId': nurseryId,
      };
      final repoAdmin = createSupportRepo();
      final adminFetched = await repoAdmin.getRequestById(ticket1.id);
      expect(adminFetched, isNotNull);
      expect(adminFetched!.id, equals(ticket1.id));
    });
  });
}

