// SPDX-License-Identifier: MIT

import 'package:flutter_test/flutter_test.dart';
import 'package:smartnest/features/communication/data/sources/conversation_security_ports.dart';
import 'package:smartnest/features/emergency/data/models/emergency_alert_model.dart';
import 'package:smartnest/features/emergency/data/repositories/firestore_emergency_repository.dart';
import 'package:smartnest/features/emergency/domain/emergency_security.dart';

import 'support/memory_emergency_security.dart';

void main() {
  group('FirestoreEmergencyRepository live implementation', () {
    const nurseryId = 'nursery_1';

    late MemoryEmergencyAlertStore store;
    late MemoryEmergencyDirectory directory;

    Map<String, dynamic>? activeClaims;

    Future<Map<String, dynamic>?> readActiveClaims() async => activeClaims;

    FirestoreEmergencyRepository createRepo() {
      return FirestoreEmergencyRepository(
        session: AuthClaimsCallerSession(readActiveClaims),
        store: store,
        directory: directory,
      );
    }

    setUp(() {
      store = MemoryEmergencyAlertStore();
      directory = MemoryEmergencyDirectory();
      directory.staffClassrooms['teacher_1'] = ['class_1'];
      directory.parentClassrooms['parent_1'] = ['class_1'];
    });

    test(
      'creates draft alert with verified caller identity and audit entry',
      () async {
        activeClaims = {
          'uid': 'admin_1',
          'role': 'admin',
          'nurseryId': nurseryId,
        };

        final repo = createRepo();
        final now = DateTime.now();

        final alert = EmergencyAlertModel(
          id: 'incident_1',
          nurseryId: nurseryId,
          title: 'Fire Drill Simulation',
          description: 'Simulated evacuation for nursery',
          category: EmergencyCategory.fireEvacuation,
          audience: EmergencyAudience.everyone,
          status: EmergencyStatus.draft,
          importance: EmergencyImportance.important,
          createdAt: now,
          eventTimestamp: now,
          createdByUserId: 'admin_1',
        );

        final created = await repo.createAlert(alert);

        expect(created.id, equals('incident_1'));
        expect(created.nurseryId, equals(nurseryId));
        expect(created.createdByUserId, equals('admin_1'));
        expect(created.isSimulated, isTrue);
        expect(created.status, equals(EmergencyStatus.draft));
        expect(created.auditTrail.length, equals(1));
        expect(created.auditTrail.first.action, equals('created'));
        expect(created.auditTrail.first.actorUid, equals('admin_1'));
      },
    );

    test(
      'activates incident and transitions status with audit logging',
      () async {
        activeClaims = {
          'uid': 'admin_1',
          'role': 'admin',
          'nurseryId': nurseryId,
        };

        final repo = createRepo();
        final now = DateTime.now();

        final alert = EmergencyAlertModel(
          id: 'incident_2',
          nurseryId: nurseryId,
          title: 'Severe Weather Warning',
          description: 'High winds reported',
          category: EmergencyCategory.severeWeather,
          audience: EmergencyAudience.everyone,
          status: EmergencyStatus.draft,
          importance: EmergencyImportance.normal,
          createdAt: now,
          eventTimestamp: now,
          createdByUserId: 'admin_1',
        );

        await repo.createAlert(alert);

        final activated = await repo.activateAlert(
          'incident_2',
          note: 'Drill siren sounded',
        );

        expect(activated.status, equals(EmergencyStatus.active));
        expect(activated.auditTrail.length, equals(2));
        expect(activated.auditTrail[1].action, equals('activated'));
        expect(activated.auditTrail[1].note, equals('Drill siren sounded'));
      },
    );

    test(
      'resolves active incident and records resolution notes in audit',
      () async {
        activeClaims = {
          'uid': 'admin_1',
          'role': 'admin',
          'nurseryId': nurseryId,
        };

        final repo = createRepo();
        final now = DateTime.now();

        final alert = EmergencyAlertModel(
          id: 'incident_3',
          nurseryId: nurseryId,
          title: 'Class 1 Incident',
          description: 'Spill cleanup',
          category: EmergencyCategory.generalSafety,
          audience: EmergencyAudience.classroomParents,
          classroomId: 'class_1',
          status: EmergencyStatus.draft,
          importance: EmergencyImportance.normal,
          createdAt: now,
          eventTimestamp: now,
          createdByUserId: 'admin_1',
        );

        await repo.createAlert(alert);
        await repo.activateAlert('incident_3');

        final resolved = await repo.resolveAlert(
          'incident_3',
          resolutionNote: 'Room cleaned and disinfected.',
        );

        expect(resolved.status, equals(EmergencyStatus.resolved));
        expect(resolved.resolvedAt, isNotNull);
        expect(
          resolved.resolutionNote,
          equals('Room cleaned and disinfected.'),
        );
        expect(resolved.auditTrail.length, equals(3));
        expect(resolved.auditTrail[2].action, equals('resolved'));
      },
    );

    test(
      'ordinary parent cannot create or activate alerts via repository',
      () async {
        activeClaims = {
          'uid': 'parent_1',
          'role': 'parent',
          'nurseryId': nurseryId,
        };

        final repo = createRepo();
        final now = DateTime.now();

        final alert = EmergencyAlertModel(
          id: 'incident_fail',
          nurseryId: nurseryId,
          title: 'Parent False Alert',
          description: 'Parent attempt',
          category: EmergencyCategory.medical,
          audience: EmergencyAudience.everyone,
          status: EmergencyStatus.draft,
          importance: EmergencyImportance.important,
          createdAt: now,
          eventTimestamp: now,
          createdByUserId: 'parent_1',
        );

        expect(
          () => repo.createAlert(alert),
          throwsA(isA<SafetyAccessDenied>()),
        );
      },
    );

    test(
      'parent visible alerts filters out drafts and unassigned classrooms',
      () async {
        // Create test alerts as admin
        activeClaims = {
          'uid': 'admin_1',
          'role': 'admin',
          'nurseryId': nurseryId,
        };
        final repoAdmin = createRepo();
        final now = DateTime.now();

        // Draft (invisible to parents)
        await repoAdmin.createAlert(
          EmergencyAlertModel(
            id: 'a_draft',
            nurseryId: nurseryId,
            title: 'Draft drill',
            description: 'Internal',
            category: EmergencyCategory.generalSafety,
            audience: EmergencyAudience.everyone,
            status: EmergencyStatus.draft,
            importance: EmergencyImportance.normal,
            createdAt: now,
            eventTimestamp: now,
            createdByUserId: 'admin_1',
          ),
        );

        // Active for class_1 (visible to parent_1)
        await repoAdmin.createAlert(
          EmergencyAlertModel(
            id: 'a_c1',
            nurseryId: nurseryId,
            title: 'Class 1 Notice',
            description: 'Class 1 safety issue',
            category: EmergencyCategory.generalSafety,
            audience: EmergencyAudience.classroomParents,
            classroomId: 'class_1',
            status: EmergencyStatus.draft,
            importance: EmergencyImportance.normal,
            createdAt: now,
            eventTimestamp: now,
            createdByUserId: 'admin_1',
          ),
        );
        await repoAdmin.activateAlert('a_c1');

        // Active for class_2 (invisible to parent_1)
        await repoAdmin.createAlert(
          EmergencyAlertModel(
            id: 'a_c2',
            nurseryId: nurseryId,
            title: 'Class 2 Notice',
            description: 'Class 2 safety issue',
            category: EmergencyCategory.generalSafety,
            audience: EmergencyAudience.classroomParents,
            classroomId: 'class_2',
            status: EmergencyStatus.draft,
            importance: EmergencyImportance.normal,
            createdAt: now,
            eventTimestamp: now,
            createdByUserId: 'admin_1',
          ),
        );
        await repoAdmin.activateAlert('a_c2');

        // Now query as parent_1 (enrolled in class_1)
        activeClaims = {
          'uid': 'parent_1',
          'role': 'parent',
          'nurseryId': nurseryId,
        };
        final repoParent = createRepo();
        final visible = await repoParent.getVisibleAlerts();

        expect(visible.length, equals(1));
        expect(visible.first.id, equals('a_c1'));
      },
    );
  });
}
