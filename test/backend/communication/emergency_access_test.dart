// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/emergency/data/models/emergency_alert_model.dart';
import 'package:smartnest/features/emergency/domain/emergency_security.dart';

void main() {
  group('Emergency alert security and audited incident states', () {
    const nurseryId = 'nursery_1';

    const adminCaller = VerifiedCaller(
      uid: 'admin_uid_1',
      role: 'admin',
      nurseryId: nurseryId,
    );

    const teacherCaller = VerifiedCaller(
      uid: 'teacher_uid_1',
      role: 'teacher',
      nurseryId: nurseryId,
    );

    const parentCaller = VerifiedCaller(
      uid: 'parent_uid_1',
      role: 'parent',
      nurseryId: nurseryId,
    );

    test('proves ordinary parents cannot create emergency alerts', () {
      final alert = EmergencyAlertModel(
        id: 'alert_p1',
        nurseryId: nurseryId,
        title: 'Parent Drill',
        description: 'Unauthorized alert attempt',
        category: EmergencyCategory.generalSafety,
        audience: EmergencyAudience.everyone,
        status: EmergencyStatus.draft,
        importance: EmergencyImportance.normal,
        createdAt: DateTime.now(),
        eventTimestamp: DateTime.now(),
        createdByUserId: parentCaller.uid,
      );

      expect(
        () => EmergencySecurityValidator.validateCreateAlert(
          caller: parentCaller,
          alert: alert,
          staffAssignedClassrooms: const [],
        ),
        throwsA(
          isA<SafetyAccessDenied>().having(
            (e) => e.message,
            'message',
            contains('Ordinary parents cannot create'),
          ),
        ),
      );
    });

    test(
      'proves ordinary parents cannot activate or resolve emergency alerts',
      () {
        final now = DateTime.now();
        final draftAlert = EmergencyAlertModel(
          id: 'alert_admin_1',
          nurseryId: nurseryId,
          title: 'Fire Evacuation',
          description: 'Drill',
          category: EmergencyCategory.fireEvacuation,
          audience: EmergencyAudience.everyone,
          status: EmergencyStatus.draft,
          importance: EmergencyImportance.important,
          createdAt: now,
          eventTimestamp: now,
          createdByUserId: adminCaller.uid,
        );

        expect(
          () => EmergencySecurityValidator.validateActivateAlert(
            caller: parentCaller,
            currentAlert: draftAlert,
            staffAssignedClassrooms: const [],
          ),
          throwsA(
            isA<SafetyAccessDenied>().having(
              (e) => e.message,
              'message',
              contains('Ordinary parents cannot activate'),
            ),
          ),
        );

        final activeAlert = draftAlert.copyWith(
          status: EmergencyStatus.active,
          auditTrail: [
            ...draftAlert.auditTrail,
            EmergencyAlertAuditEntry(
              action: 'activated',
              actorUid: adminCaller.uid,
              actorRole: adminCaller.role,
              timestamp: now,
            ),
          ],
        );

        expect(
          () => EmergencySecurityValidator.validateResolveAlert(
            caller: parentCaller,
            currentAlert: activeAlert,
            staffAssignedClassrooms: const [],
          ),
          throwsA(
            isA<SafetyAccessDenied>().having(
              (e) => e.message,
              'message',
              contains('Ordinary parents cannot resolve'),
            ),
          ),
        );
      },
    );

    test(
      'teacher can create and activate incident only for assigned classroom',
      () {
        final now = DateTime.now();
        final alertForOtherClass = EmergencyAlertModel(
          id: 'alert_t_other',
          nurseryId: nurseryId,
          title: 'Class 2 Spill',
          description: 'Water leak',
          category: EmergencyCategory.generalSafety,
          audience: EmergencyAudience.classroomParents,
          classroomId: 'class_2',
          status: EmergencyStatus.draft,
          importance: EmergencyImportance.normal,
          createdAt: now,
          eventTimestamp: now,
          createdByUserId: teacherCaller.uid,
        );

        // Teacher assigned to class_1 only
        expect(
          () => EmergencySecurityValidator.validateCreateAlert(
            caller: teacherCaller,
            alert: alertForOtherClass,
            staffAssignedClassrooms: const ['class_1'],
          ),
          throwsA(
            isA<SafetyAccessDenied>().having(
              (e) => e.message,
              'message',
              contains('Teacher is not assigned'),
            ),
          ),
        );

        final alertForAssignedClass = alertForOtherClass.copyWith(
          classroomId: 'class_1',
        );

        // Assigned class succeeds
        expect(
          () => EmergencySecurityValidator.validateCreateAlert(
            caller: teacherCaller,
            alert: alertForAssignedClass,
            staffAssignedClassrooms: const ['class_1'],
          ),
          returnsNormally,
        );

        // Teacher can activate for assigned classroom
        expect(
          () => EmergencySecurityValidator.validateActivateAlert(
            caller: teacherCaller,
            currentAlert: alertForAssignedClass,
            staffAssignedClassrooms: const ['class_1'],
          ),
          returnsNormally,
        );
      },
    );

    test(
      'auditable transitions remain immutable and past records are preserved',
      () {
        final now = DateTime.now();
        final entry1 = EmergencyAlertAuditEntry(
          action: 'created',
          actorUid: adminCaller.uid,
          actorRole: adminCaller.role,
          timestamp: now.subtract(const Duration(hours: 1)),
        );
        final entry2 = EmergencyAlertAuditEntry(
          action: 'activated',
          actorUid: adminCaller.uid,
          actorRole: adminCaller.role,
          timestamp: now.subtract(const Duration(minutes: 30)),
        );
        final entry3 = EmergencyAlertAuditEntry(
          action: 'resolved',
          actorUid: adminCaller.uid,
          actorRole: adminCaller.role,
          timestamp: now,
          note: 'All clear',
        );

        final originalTrail = [entry1, entry2];
        final validUpdatedTrail = [entry1, entry2, entry3];

        expect(
          () => EmergencySecurityValidator.validateAuditImmutability(
            existingTrail: originalTrail,
            newTrail: validUpdatedTrail,
          ),
          returnsNormally,
        );

        // Tampering with actorUid in historical record
        final tamperedTrail = [
          EmergencyAlertAuditEntry(
            action: 'created',
            actorUid: 'tampered_uid',
            actorRole: adminCaller.role,
            timestamp: entry1.timestamp,
          ),
          entry2,
          entry3,
        ];

        expect(
          () => EmergencySecurityValidator.validateAuditImmutability(
            existingTrail: originalTrail,
            newTrail: tamperedTrail,
          ),
          throwsA(
            isA<ImmutableAuditException>().having(
              (e) => e.message,
              'message',
              contains('cannot be mutated or overwritten'),
            ),
          ),
        );

        // Deleting a past record
        expect(
          () => EmergencySecurityValidator.validateAuditImmutability(
            existingTrail: originalTrail,
            newTrail: [entry2],
          ),
          throwsA(
            isA<ImmutableAuditException>().having(
              (e) => e.message,
              'message',
              contains('cannot decrease'),
            ),
          ),
        );
      },
    );

    test(
      'parent records are filtered by classroom and role, hiding drafts',
      () {
        final now = DateTime.now();
        final draft = EmergencyAlertModel(
          id: 'a_draft',
          nurseryId: nurseryId,
          title: 'Draft',
          description: 'Draft',
          category: EmergencyCategory.generalSafety,
          audience: EmergencyAudience.everyone,
          status: EmergencyStatus.draft,
          importance: EmergencyImportance.normal,
          createdAt: now,
          eventTimestamp: now,
          createdByUserId: adminCaller.uid,
        );

        final class1Alert = draft.copyWith(
          id: 'a_c1',
          audience: EmergencyAudience.classroomParents,
          classroomId: 'class_1',
          status: EmergencyStatus.active,
        );

        final class2Alert = draft.copyWith(
          id: 'a_c2',
          audience: EmergencyAudience.classroomParents,
          classroomId: 'class_2',
          status: EmergencyStatus.active,
        );

        final staffOnlyAlert = draft.copyWith(
          id: 'a_staff',
          audience: EmergencyAudience.allTeachers,
          status: EmergencyStatus.active,
        );

        // Parent with child in class_1:
        // Draft -> false
        expect(
          EmergencySecurityValidator.isAlertVisible(
            caller: parentCaller,
            alert: draft,
            callerClassrooms: const ['class_1'],
          ),
          isFalse,
        );

        // class_1 alert -> true
        expect(
          EmergencySecurityValidator.isAlertVisible(
            caller: parentCaller,
            alert: class1Alert,
            callerClassrooms: const ['class_1'],
          ),
          isTrue,
        );

        // class_2 alert -> false
        expect(
          EmergencySecurityValidator.isAlertVisible(
            caller: parentCaller,
            alert: class2Alert,
            callerClassrooms: const ['class_1'],
          ),
          isFalse,
        );

        // staff only -> false
        expect(
          EmergencySecurityValidator.isAlertVisible(
            caller: parentCaller,
            alert: staffOnlyAlert,
            callerClassrooms: const ['class_1'],
          ),
          isFalse,
        );
      },
    );

    test('labels simulated events and preserves unconfirmed external dispatch state', () {
      final now = DateTime.now();
      final alert = EmergencyAlertModel(
        id: 'a_sim',
        nurseryId: nurseryId,
        title: 'Weather Warning',
        description: 'Heavy rain drill',
        category: EmergencyCategory.severeWeather,
        audience: EmergencyAudience.everyone,
        status: EmergencyStatus.draft,
        importance: EmergencyImportance.important,
        createdAt: now,
        eventTimestamp: now,
        createdByUserId: adminCaller.uid,
      );

      expect(alert.isSimulated, isTrue);
      expect(alert.simulationLabel, contains('[SIMULATED]'));
      expect(alert.dispatchStatus, equals('simulated_no_dispatch'));
    });
  });
}
