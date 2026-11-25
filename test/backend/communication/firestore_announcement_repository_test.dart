// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/announcement/data/models/announcement_model.dart';
import 'package:smartnest/features/communication/data/repositories/firestore_announcement_repository.dart';
import 'package:smartnest/features/communication/data/services/announcement_publication_service.dart';
import 'package:smartnest/features/communication/domain/announcement_security.dart';

import 'support/memory_announcement_security.dart';

void main() {
  group('FirestoreAnnouncementRepository', () {
    late MemoryAnnouncementDirectory directory;
    late MemoryAnnouncementStore store;

    setUp(() {
      directory = MemoryAnnouncementDirectory()..seedFixtures();
      store = MemoryAnnouncementStore();
    });

    test('scoped announcement queries return role- and classroom-appropriate records', () async {
      // Seed store with announcements
      final allAnnouncements = [
        AnnouncementModel(
          id: 'ann_all',
          nurseryId: 'nursery_a',
          title: 'All Nursery Notice',
          description: 'Everyone notice',
          category: AnnouncementCategory.general,
          audience: AnnouncementAudience.everyone,
          state: AnnouncementState.published,
          importance: AnnouncementImportance.normal,
          publicationDate: DateTime.now(),
        ),
        AnnouncementModel(
          id: 'ann_parents',
          nurseryId: 'nursery_a',
          title: 'All Parents Notice',
          description: 'Parents notice',
          category: AnnouncementCategory.reminders,
          audience: AnnouncementAudience.allParents,
          state: AnnouncementState.published,
          importance: AnnouncementImportance.normal,
          publicationDate: DateTime.now(),
        ),
        AnnouncementModel(
          id: 'ann_teachers',
          nurseryId: 'nursery_a',
          title: 'Teachers Only Notice',
          description: 'Staff briefing',
          category: AnnouncementCategory.general,
          audience: AnnouncementAudience.allTeachers,
          state: AnnouncementState.published,
          importance: AnnouncementImportance.normal,
          publicationDate: DateTime.now(),
        ),
        AnnouncementModel(
          id: 'ann_explorers',
          nurseryId: 'nursery_a',
          title: 'Explorers Classroom',
          description: 'Explorers specific',
          category: AnnouncementCategory.classroomUpdates,
          audience: AnnouncementAudience.classroomParents,
          classroomId: 'classroom_explorers',
          classroomIds: const ['classroom_explorers'],
          state: AnnouncementState.published,
          importance: AnnouncementImportance.normal,
          publicationDate: DateTime.now(),
        ),
        AnnouncementModel(
          id: 'ann_sprouts',
          nurseryId: 'nursery_a',
          title: 'Sprouts Classroom',
          description: 'Sprouts specific',
          category: AnnouncementCategory.classroomUpdates,
          audience: AnnouncementAudience.classroomParents,
          classroomId: 'classroom_sprouts',
          classroomIds: const ['classroom_sprouts'],
          state: AnnouncementState.published,
          importance: AnnouncementImportance.normal,
          publicationDate: DateTime.now(),
        ),
        AnnouncementModel(
          id: 'ann_draft',
          nurseryId: 'nursery_a',
          title: 'Draft',
          description: 'Draft not published',
          category: AnnouncementCategory.general,
          audience: AnnouncementAudience.everyone,
          state: AnnouncementState.draft,
          importance: AnnouncementImportance.normal,
          publicationDate: DateTime.now(),
          authorUid: 'admin_1',
        ),
        AnnouncementModel(
          id: 'ann_tenant_b',
          nurseryId: 'nursery_b',
          title: 'Tenant B',
          description: 'Other nursery',
          category: AnnouncementCategory.general,
          audience: AnnouncementAudience.everyone,
          state: AnnouncementState.published,
          importance: AnnouncementImportance.normal,
          publicationDate: DateTime.now(),
        ),
      ];

      for (final a in allAnnouncements) {
        await store.saveAnnouncement(a);
      }

      // 1. Parent Kasuni (has child in classroom_explorers)
      final kasuniSession = TestCallerSession(
        const VerifiedCaller(
          uid: 'parent_kasuni',
          role: 'parent',
          nurseryId: 'nursery_a',
        ),
      );
      final kasuniPubService = AnnouncementPublicationService(
        store: store,
        directory: directory,
        session: kasuniSession,
      );
      final kasuniRepo = FirestoreAnnouncementRepository(
        session: kasuniSession,
        store: store,
        directory: directory,
        commands: kasuniPubService,
      );

      final kasuniList = await kasuniRepo.getAnnouncements();
      final kasuniIds = kasuniList.map((a) => a.id).toSet();
      expect(
        kasuniIds,
        containsAll(['ann_all', 'ann_parents', 'ann_explorers']),
      );
      expect(kasuniIds, isNot(contains('ann_sprouts'))); // Other classroom
      expect(kasuniIds, isNot(contains('ann_teachers'))); // Teacher-only
      expect(kasuniIds, isNot(contains('ann_draft'))); // Draft
      expect(kasuniIds, isNot(contains('ann_tenant_b'))); // Other nursery

      // 2. Teacher Nethmi (teaches classroom_explorers)
      final nethmiSession = TestCallerSession(
        const VerifiedCaller(
          uid: 'teacher_nethmi',
          role: 'teacher',
          nurseryId: 'nursery_a',
        ),
      );
      final nethmiPubService = AnnouncementPublicationService(
        store: store,
        directory: directory,
        session: nethmiSession,
      );
      final nethmiRepo = FirestoreAnnouncementRepository(
        session: nethmiSession,
        store: store,
        directory: directory,
        commands: nethmiPubService,
      );

      final nethmiList = await nethmiRepo.getAnnouncements();
      final nethmiIds = nethmiList.map((a) => a.id).toSet();
      expect(
        nethmiIds,
        containsAll(['ann_all', 'ann_teachers', 'ann_explorers']),
      );
      expect(nethmiIds, isNot(contains('ann_sprouts'))); // Unassigned classroom
      expect(nethmiIds, isNot(contains('ann_parents'))); // Parents-only
      expect(nethmiIds, isNot(contains('ann_draft'))); // Other person's draft

      // 3. Admin in nursery_a sees all nursery_a records
      final adminSession = TestCallerSession(
        const VerifiedCaller(
          uid: 'admin_1',
          role: 'admin',
          nurseryId: 'nursery_a',
        ),
      );
      final adminPubService = AnnouncementPublicationService(
        store: store,
        directory: directory,
        session: adminSession,
      );
      final adminRepo = FirestoreAnnouncementRepository(
        session: adminSession,
        store: store,
        directory: directory,
        commands: adminPubService,
      );

      final adminList = await adminRepo.getAnnouncements();
      final adminIds = adminList.map((a) => a.id).toSet();
      expect(
        adminIds,
        containsAll([
          'ann_all',
          'ann_parents',
          'ann_teachers',
          'ann_explorers',
          'ann_sprouts',
          'ann_draft',
        ]),
      );
      expect(adminIds, isNot(contains('ann_tenant_b'))); // Other nursery
    });

    test(
      'real-time stream delivers published announcements to scoped readers',
      () async {
        final kasuniSession = TestCallerSession(
          const VerifiedCaller(
            uid: 'parent_kasuni',
            role: 'parent',
            nurseryId: 'nursery_a',
          ),
        );
        final pubService = AnnouncementPublicationService(
          store: store,
          directory: directory,
          session: kasuniSession,
        );
        final kasuniRepo = FirestoreAnnouncementRepository(
          session: kasuniSession,
          store: store,
          directory: directory,
          commands: pubService,
        );

        final expectation = expectLater(
          kasuniRepo.watchAnnouncements(),
          emitsThrough(
            predicate<List<AnnouncementModel>>((list) {
              return list.length == 1 && list.first.id == 'ann_live';
            }),
          ),
        );

        await store.saveAnnouncement(
          AnnouncementModel(
            id: 'ann_live',
            nurseryId: 'nursery_a',
            title: 'Live Notice',
            description: 'Real-time publication',
            category: AnnouncementCategory.general,
            audience: AnnouncementAudience.everyone,
            state: AnnouncementState.published,
            importance: AnnouncementImportance.normal,
            publicationDate: DateTime.now(),
          ),
        );

        await expectation;
      },
    );
  });
}
