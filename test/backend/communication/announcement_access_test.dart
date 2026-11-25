// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/announcement/data/models/announcement_model.dart';
import 'package:smartnest/features/communication/data/services/announcement_publication_service.dart';
import 'package:smartnest/features/communication/domain/announcement_security.dart';

import 'support/memory_announcement_security.dart';

void main() {
  group('Announcement security and publication access', () {
    late MemoryAnnouncementDirectory directory;
    late MemoryAnnouncementStore store;

    setUp(() {
      directory = MemoryAnnouncementDirectory()..seedFixtures();
      store = MemoryAnnouncementStore();
    });

    test(
      'missing target throws AnnouncementNotFound for publish and archive',
      () async {
        final session = TestCallerSession(
          const VerifiedCaller(
            uid: 'admin_1',
            role: 'admin',
            nurseryId: 'nursery_a',
          ),
        );
        final service = AnnouncementPublicationService(
          store: store,
          directory: directory,
          session: session,
        );

        expect(
          () => service.publishAnnouncement(announcementId: 'non_existent_id'),
          throwsA(isA<AnnouncementNotFound>()),
        );

        expect(
          () => service.archiveAnnouncement(announcementId: 'non_existent_id'),
          throwsA(isA<AnnouncementNotFound>()),
        );
      },
    );

    test(
      'admin can create draft, publish, and archive nursery announcements',
      () async {
        final session = TestCallerSession(
          const VerifiedCaller(
            uid: 'admin_1',
            role: 'admin',
            nurseryId: 'nursery_a',
          ),
        );
        final service = AnnouncementPublicationService(
          store: store,
          directory: directory,
          session: session,
        );

        final draft = await service.createDraft(
          AnnouncementModel(
            id: 'ann_welcome',
            title: 'Welcome Back',
            description: 'Welcome to term 1',
            category: AnnouncementCategory.general,
            audience: AnnouncementAudience.everyone,
            state: AnnouncementState.draft,
            importance: AnnouncementImportance.normal,
            publicationDate: DateTime.now(),
          ),
        );

        expect(draft.id, 'ann_welcome');
        expect(draft.state, AnnouncementState.draft);
        expect(draft.publishedAt, isNull);
        expect(draft.nurseryId, 'nursery_a');

        final published = await service.publishAnnouncement(
          announcementId: 'ann_welcome',
        );

        expect(published.state, AnnouncementState.published);
        expect(published.publishedAt, isNotNull);
        expect(published.publisherId, 'admin_1');

        final archived = await service.archiveAnnouncement(
          announcementId: 'ann_welcome',
        );

        expect(archived.state, AnnouncementState.archived);

        // Republishing archived is rejected
        expect(
          () => service.publishAnnouncement(announcementId: 'ann_welcome'),
          throwsA(isA<AnnouncementAccessDenied>()),
        );
      },
    );

    test(
      'clients cannot rewrite audience or expand classrooms during publish',
      () async {
        final session = TestCallerSession(
          const VerifiedCaller(
            uid: 'admin_1',
            role: 'admin',
            nurseryId: 'nursery_a',
          ),
        );
        final service = AnnouncementPublicationService(
          store: store,
          directory: directory,
          session: session,
        );

        await service.createDraft(
          AnnouncementModel(
            id: 'ann_explorers_trip',
            title: 'Explorers Trip',
            description: 'Field trip info',
            category: AnnouncementCategory.events,
            audience: AnnouncementAudience.classroomParents,
            classroomId: 'classroom_explorers',
            classroomIds: const ['classroom_explorers'],
            state: AnnouncementState.draft,
            importance: AnnouncementImportance.important,
            publicationDate: DateTime.now(),
          ),
        );

        // Attempt to change audience to everyone
        expect(
          () => service.publishAnnouncement(
            announcementId: 'ann_explorers_trip',
            clientOverrides: {'audience': 'everyone'},
          ),
          throwsA(
            isA<AnnouncementAccessDenied>().having(
              (e) => e.code,
              'code',
              'permission-denied',
            ),
          ),
        );

        // Attempt to expand classroomIds
        expect(
          () => service.publishAnnouncement(
            announcementId: 'ann_explorers_trip',
            clientOverrides: {
              'classroomIds': ['classroom_explorers', 'classroom_sprouts'],
            },
          ),
          throwsA(
            isA<AnnouncementAccessDenied>().having(
              (e) => e.code,
              'code',
              'permission-denied',
            ),
          ),
        );

        // Attempt to supply forbidden field nurseryId
        expect(
          () => service.publishAnnouncement(
            announcementId: 'ann_explorers_trip',
            clientOverrides: {'nurseryId': 'nursery_b'},
          ),
          throwsA(
            isA<AnnouncementAccessDenied>().having(
              (e) => e.code,
              'code',
              'permission-denied',
            ),
          ),
        );
      },
    );

    test('teacher can draft and publish for assigned classroom only', () async {
      final teacherSession = TestCallerSession(
        const VerifiedCaller(
          uid: 'teacher_nethmi',
          role: 'teacher',
          nurseryId: 'nursery_a',
        ),
      );
      final service = AnnouncementPublicationService(
        store: store,
        directory: directory,
        session: teacherSession,
      );

      // Cannot draft nursery-wide
      expect(
        () => service.createDraft(
          AnnouncementModel(
            id: 'ann_nursery_wide',
            title: 'School Closure',
            description: 'Closed tomorrow',
            category: AnnouncementCategory.importantNotices,
            audience: AnnouncementAudience.everyone,
            state: AnnouncementState.draft,
            importance: AnnouncementImportance.important,
            publicationDate: DateTime.now(),
          ),
        ),
        throwsA(isA<AnnouncementAccessDenied>()),
      );

      // Cannot draft for unassigned classroom (classroom_sprouts)
      expect(
        () => service.createDraft(
          AnnouncementModel(
            id: 'ann_sprouts_note',
            title: 'Sprouts Note',
            description: 'Note for sprouts',
            category: AnnouncementCategory.classroomUpdates,
            audience: AnnouncementAudience.classroomParents,
            classroomId: 'classroom_sprouts',
            state: AnnouncementState.draft,
            importance: AnnouncementImportance.normal,
            publicationDate: DateTime.now(),
          ),
        ),
        throwsA(isA<AnnouncementAccessDenied>()),
      );

      // Can draft for assigned classroom (classroom_explorers)
      final draft = await service.createDraft(
        AnnouncementModel(
          id: 'ann_explorers_craft',
          title: 'Craft Project',
          description: 'Bring recyclables',
          category: AnnouncementCategory.classroomUpdates,
          audience: AnnouncementAudience.classroomParents,
          classroomId: 'classroom_explorers',
          state: AnnouncementState.draft,
          importance: AnnouncementImportance.normal,
          publicationDate: DateTime.now(),
        ),
      );
      expect(draft.id, 'ann_explorers_craft');

      // Can publish for assigned classroom
      final published = await service.publishAnnouncement(
        announcementId: 'ann_explorers_craft',
      );
      expect(published.state, AnnouncementState.published);
      expect(published.publisherId, 'teacher_nethmi');

      // Teacher cannot archive announcements (admin only)
      expect(
        () =>
            service.archiveAnnouncement(announcementId: 'ann_explorers_craft'),
        throwsA(isA<AnnouncementAccessDenied>()),
      );
    });

    test('parent role cannot create, publish, or archive', () async {
      final parentSession = TestCallerSession(
        const VerifiedCaller(
          uid: 'parent_kasuni',
          role: 'parent',
          nurseryId: 'nursery_a',
        ),
      );
      final service = AnnouncementPublicationService(
        store: store,
        directory: directory,
        session: parentSession,
      );

      expect(
        () => service.createDraft(
          AnnouncementModel(
            id: 'ann_parent',
            title: 'Parent Post',
            description: 'Can we meet?',
            category: AnnouncementCategory.general,
            audience: AnnouncementAudience.everyone,
            state: AnnouncementState.draft,
            importance: AnnouncementImportance.normal,
            publicationDate: DateTime.now(),
          ),
        ),
        throwsA(isA<AnnouncementAccessDenied>()),
      );

      expect(
        () => service.publishAnnouncement(announcementId: 'any_id'),
        throwsA(isA<AnnouncementNotFound>()),
      );

      expect(
        () => service.archiveAnnouncement(announcementId: 'any_id'),
        throwsA(isA<AnnouncementNotFound>()),
      );
    });

    test('parent visibility is strictly scoped to published records and matching classroom', () {
      const parentKasuni = VerifiedCaller(
        uid: 'parent_kasuni',
        role: 'parent',
        nurseryId: 'nursery_a',
      );
      final kasuniClassrooms = ['classroom_explorers'];

      final publishedGeneral = AnnouncementModel(
        id: 'ann_1',
        nurseryId: 'nursery_a',
        title: 'General News',
        description: 'Open day next week',
        category: AnnouncementCategory.events,
        audience: AnnouncementAudience.everyone,
        state: AnnouncementState.published,
        importance: AnnouncementImportance.normal,
        publicationDate: DateTime.now(),
      );

      final publishedExplorers = AnnouncementModel(
        id: 'ann_2',
        nurseryId: 'nursery_a',
        title: 'Explorers News',
        description: 'Water play tomorrow',
        category: AnnouncementCategory.classroomUpdates,
        audience: AnnouncementAudience.classroomParents,
        classroomId: 'classroom_explorers',
        classroomIds: const ['classroom_explorers'],
        state: AnnouncementState.published,
        importance: AnnouncementImportance.normal,
        publicationDate: DateTime.now(),
      );

      final publishedSprouts = AnnouncementModel(
        id: 'ann_3',
        nurseryId: 'nursery_a',
        title: 'Sprouts News',
        description: 'Nap time reminder',
        category: AnnouncementCategory.classroomUpdates,
        audience: AnnouncementAudience.classroomParents,
        classroomId: 'classroom_sprouts',
        classroomIds: const ['classroom_sprouts'],
        state: AnnouncementState.published,
        importance: AnnouncementImportance.normal,
        publicationDate: DateTime.now(),
      );

      final draftExplorers = AnnouncementModel(
        id: 'ann_4',
        nurseryId: 'nursery_a',
        title: 'Draft Notice',
        description: 'Still drafting',
        category: AnnouncementCategory.classroomUpdates,
        audience: AnnouncementAudience.classroomParents,
        classroomId: 'classroom_explorers',
        classroomIds: const ['classroom_explorers'],
        state: AnnouncementState.draft,
        importance: AnnouncementImportance.normal,
        publicationDate: DateTime.now(),
      );

      final teachersOnly = AnnouncementModel(
        id: 'ann_5',
        nurseryId: 'nursery_a',
        title: 'Staff Only',
        description: 'Staff training',
        category: AnnouncementCategory.general,
        audience: AnnouncementAudience.allTeachers,
        state: AnnouncementState.published,
        importance: AnnouncementImportance.normal,
        publicationDate: DateTime.now(),
      );

      final otherNursery = AnnouncementModel(
        id: 'ann_6',
        nurseryId: 'nursery_b',
        title: 'Other Nursery',
        description: 'Nursery B announcement',
        category: AnnouncementCategory.general,
        audience: AnnouncementAudience.everyone,
        state: AnnouncementState.published,
        importance: AnnouncementImportance.normal,
        publicationDate: DateTime.now(),
      );

      // General published is visible to parent
      expect(
        AnnouncementSecurityValidator.isVisible(
          caller: parentKasuni,
          announcement: publishedGeneral,
          userLinkedStudentClassroomIds: kasuniClassrooms,
          staffAssignedClassroomIds: const [],
        ),
        isTrue,
      );

      // Child's classroom announcement is visible to parent
      expect(
        AnnouncementSecurityValidator.isVisible(
          caller: parentKasuni,
          announcement: publishedExplorers,
          userLinkedStudentClassroomIds: kasuniClassrooms,
          staffAssignedClassroomIds: const [],
        ),
        isTrue,
      );

      // Other classroom announcement is NOT visible to parent
      expect(
        AnnouncementSecurityValidator.isVisible(
          caller: parentKasuni,
          announcement: publishedSprouts,
          userLinkedStudentClassroomIds: kasuniClassrooms,
          staffAssignedClassroomIds: const [],
        ),
        isFalse,
      );

      // Draft announcement is NOT visible to parent
      expect(
        AnnouncementSecurityValidator.isVisible(
          caller: parentKasuni,
          announcement: draftExplorers,
          userLinkedStudentClassroomIds: kasuniClassrooms,
          staffAssignedClassroomIds: const [],
        ),
        isFalse,
      );

      // Teacher-only announcement is NOT visible to parent
      expect(
        AnnouncementSecurityValidator.isVisible(
          caller: parentKasuni,
          announcement: teachersOnly,
          userLinkedStudentClassroomIds: kasuniClassrooms,
          staffAssignedClassroomIds: const [],
        ),
        isFalse,
      );

      // Other nursery announcement is NOT visible to parent
      expect(
        AnnouncementSecurityValidator.isVisible(
          caller: parentKasuni,
          announcement: otherNursery,
          userLinkedStudentClassroomIds: kasuniClassrooms,
          staffAssignedClassroomIds: const [],
        ),
        isFalse,
      );
    });

    test('teacher sees assigned classroom announcements and general notices, but not other classrooms', () {
      const teacherNethmi = VerifiedCaller(
        uid: 'teacher_nethmi',
        role: 'teacher',
        nurseryId: 'nursery_a',
      );
      final nethmiAssigned = ['classroom_explorers'];

      final publishedExplorers = AnnouncementModel(
        id: 'ann_e',
        nurseryId: 'nursery_a',
        title: 'Explorers Note',
        description: 'Explorers',
        category: AnnouncementCategory.classroomUpdates,
        audience: AnnouncementAudience.classroomParents,
        classroomIds: const ['classroom_explorers'],
        state: AnnouncementState.published,
        importance: AnnouncementImportance.normal,
        publicationDate: DateTime.now(),
      );

      final publishedSprouts = AnnouncementModel(
        id: 'ann_s',
        nurseryId: 'nursery_a',
        title: 'Sprouts Note',
        description: 'Sprouts',
        category: AnnouncementCategory.classroomUpdates,
        audience: AnnouncementAudience.classroomParents,
        classroomIds: const ['classroom_sprouts'],
        state: AnnouncementState.published,
        importance: AnnouncementImportance.normal,
        publicationDate: DateTime.now(),
      );

      final otherTeacherDraft = AnnouncementModel(
        id: 'ann_d',
        nurseryId: 'nursery_a',
        title: 'Draft',
        description: 'Sarah draft',
        category: AnnouncementCategory.classroomUpdates,
        audience: AnnouncementAudience.classroomTeachers,
        classroomIds: const ['classroom_sprouts'],
        state: AnnouncementState.draft,
        importance: AnnouncementImportance.normal,
        publicationDate: DateTime.now(),
        authorUid: 'teacher_sarah',
      );

      // Teacher sees assigned classroom
      expect(
        AnnouncementSecurityValidator.isVisible(
          caller: teacherNethmi,
          announcement: publishedExplorers,
          userLinkedStudentClassroomIds: const [],
          staffAssignedClassroomIds: nethmiAssigned,
        ),
        isTrue,
      );

      // Teacher does NOT see unassigned classroom
      expect(
        AnnouncementSecurityValidator.isVisible(
          caller: teacherNethmi,
          announcement: publishedSprouts,
          userLinkedStudentClassroomIds: const [],
          staffAssignedClassroomIds: nethmiAssigned,
        ),
        isFalse,
      );

      // Teacher does NOT see other teacher's draft
      expect(
        AnnouncementSecurityValidator.isVisible(
          caller: teacherNethmi,
          announcement: otherTeacherDraft,
          userLinkedStudentClassroomIds: const [],
          staffAssignedClassroomIds: nethmiAssigned,
        ),
        isFalse,
      );
    });
  });
}
