import test from "node:test";
import assert from "node:assert/strict";
import {
  createEmergencyAlert,
  activateEmergencyAlert,
  resolveEmergencyAlert,
  cancelEmergencyAlert,
  assertAuditImmutability,
  filterAlertsForCaller,
  VerifiedCaller,
  ScopedEmergencyAlert,
} from "../../src/modules/communication/emergency_incident_access.js";

const nurseryId = "nursery_1";

const adminCaller: VerifiedCaller = {
  uid: "admin_uid_1",
  role: "admin",
  nurseryId,
};

const teacherCaller: VerifiedCaller = {
  uid: "teacher_uid_1",
  role: "teacher",
  nurseryId,
};

const parentCaller: VerifiedCaller = {
  uid: "parent_uid_1",
  role: "parent",
  nurseryId,
};

test("communication emergency incident access", async (t) => {
  await t.test(
    "proves ordinary parents cannot create emergency alerts",
    () => {
      assert.throws(
        () => {
          createEmergencyAlert({
            caller: parentCaller,
            alertInput: {
              title: "Fire Drill",
              description: "Simulated fire drill",
              category: "fireEvacuation",
              audience: "everyone",
            },
          });
        },
        /PERMISSION_DENIED.*parents cannot create/
      );
    }
  );

  await t.test(
    "proves ordinary parents cannot activate or resolve emergency alerts",
    () => {
      const draft = createEmergencyAlert({
        caller: adminCaller,
        alertInput: {
          title: "Weather Warning",
          description: "Storm warning",
          category: "severeWeather",
          audience: "everyone",
        },
      });

      assert.throws(
        () => {
          activateEmergencyAlert({
            caller: parentCaller,
            existingAlert: draft,
          });
        },
        /PERMISSION_DENIED.*parents cannot activate/
      );

      // Simulate activated alert
      const active = activateEmergencyAlert({
        caller: adminCaller,
        existingAlert: draft,
      });

      assert.throws(
        () => {
          resolveEmergencyAlert({
            caller: parentCaller,
            existingAlert: active,
            resolutionNote: "Parent tried resolving",
          });
        },
        /PERMISSION_DENIED.*parents cannot resolve/
      );
    }
  );

  await t.test(
    "teacher can create and activate incident only for assigned classroom",
    () => {
      // Unassigned classroom fails
      assert.throws(
        () => {
          createEmergencyAlert({
            caller: teacherCaller,
            alertInput: {
              title: "Class 2 medical drill",
              description: "Drill in class 2",
              category: "medical",
              audience: "classroomParents",
              classroomId: "class_2",
            },
            staffAssignedClassrooms: ["class_1"],
          });
        },
        /PERMISSION_DENIED.*not assigned to the affected classroom/
      );

      // Assigned classroom succeeds
      const draft = createEmergencyAlert({
        caller: teacherCaller,
        alertInput: {
          title: "Class 1 safety issue",
          description: "Minor spill in room 1",
          category: "generalSafety",
          audience: "classroomParents",
          classroomId: "class_1",
        },
        staffAssignedClassrooms: ["class_1"],
      });

      assert.equal(draft.status, "draft");
      assert.equal(draft.createdByUserId, teacherCaller.uid);
      assert.equal(draft.classroomId, "class_1");

      const active = activateEmergencyAlert({
        caller: teacherCaller,
        existingAlert: draft,
        staffAssignedClassrooms: ["class_1"],
      });

      assert.equal(active.status, "active");
      assert.equal(active.auditTrail.length, 2);
      assert.equal(active.auditTrail[1].action, "activated");
      assert.equal(active.auditTrail[1].actorUid, teacherCaller.uid);
    }
  );

  await t.test(
    "auditable transitions remain immutable and cannot be tampered with",
    () => {
      const draft = createEmergencyAlert({
        caller: adminCaller,
        alertInput: {
          title: "Fire Evacuation Simulation",
          description: "Annual evacuation test",
          category: "fireEvacuation",
          audience: "everyone",
        },
      });

      const active = activateEmergencyAlert({
        caller: adminCaller,
        existingAlert: draft,
        note: "Triggered by safety warden",
      });

      const resolved = resolveEmergencyAlert({
        caller: adminCaller,
        existingAlert: active,
        resolutionNote: "All children safely returned to classrooms.",
      });

      assert.equal(resolved.status, "resolved");
      assert.equal(resolved.auditTrail.length, 3);
      assert.equal(resolved.auditTrail[0].action, "created");
      assert.equal(resolved.auditTrail[1].action, "activated");
      assert.equal(resolved.auditTrail[2].action, "resolved");

      // Verify that mutating a past audit entry throws IMMUTABLE_AUDIT
      const forgedTrail = JSON.parse(JSON.stringify(resolved.auditTrail));
      forgedTrail[0].actorUid = "attacker_uid";

      assert.throws(
        () => {
          assertAuditImmutability(resolved.auditTrail, forgedTrail);
        },
        /IMMUTABLE_AUDIT.*Historical audit records cannot be mutated/
      );

      // Verify that deleting a past audit entry throws IMMUTABLE_AUDIT
      assert.throws(
        () => {
          assertAuditImmutability(resolved.auditTrail, [forgedTrail[2]]);
        },
        /IMMUTABLE_AUDIT.*Historical audit records cannot be deleted/
      );
    }
  );

  await t.test(
    "parent records are filtered by classroom and role, hiding drafts",
    () => {
      const draftAlert = createEmergencyAlert({
        caller: adminCaller,
        alertInput: {
          id: "alert_draft_1",
          title: "Draft Alert",
          description: "Internal preview",
          category: "generalSafety",
          audience: "everyone",
        },
      });

      const class1Alert = activateEmergencyAlert({
        caller: adminCaller,
        existingAlert: createEmergencyAlert({
          caller: adminCaller,
          alertInput: {
            id: "alert_c1",
            title: "Class 1 Incident",
            description: "Class 1 only",
            category: "generalSafety",
            audience: "classroomParents",
            classroomId: "class_1",
          },
        }),
      });

      const class2Alert = activateEmergencyAlert({
        caller: adminCaller,
        existingAlert: createEmergencyAlert({
          caller: adminCaller,
          alertInput: {
            id: "alert_c2",
            title: "Class 2 Incident",
            description: "Class 2 only",
            category: "generalSafety",
            audience: "classroomParents",
            classroomId: "class_2",
          },
        }),
      });

      const staffOnlyAlert = activateEmergencyAlert({
        caller: adminCaller,
        existingAlert: createEmergencyAlert({
          caller: adminCaller,
          alertInput: {
            id: "alert_staff",
            title: "Staff drill",
            description: "Staff drill",
            category: "generalSafety",
            audience: "allTeachers",
          },
        }),
      });

      const alerts: ScopedEmergencyAlert[] = [
        draftAlert,
        class1Alert,
        class2Alert,
        staffOnlyAlert,
      ];

      // Parent with child in class_1 only
      const visibleToParent = filterAlertsForCaller({
        caller: parentCaller,
        alerts,
        callerClassrooms: ["class_1"],
      });

      assert.equal(visibleToParent.length, 1);
      assert.equal(visibleToParent[0].id, "alert_c1");
      // Does not see class_2, staff drill, or draft!
      assert.ok(!visibleToParent.some((a) => a.id === "alert_draft_1"));
      assert.ok(!visibleToParent.some((a) => a.id === "alert_c2"));
      assert.ok(!visibleToParent.some((a) => a.id === "alert_staff"));
    }
  );

  await t.test(
    "labels simulated events and does not claim unconfirmed external dispatch",
    () => {
      const alert = createEmergencyAlert({
        caller: adminCaller,
        alertInput: {
          title: "Evacuation Drill",
          description: "Simulated fire drill",
          category: "fireEvacuation",
          audience: "everyone",
        },
      });

      assert.equal(alert.isSimulated, true);
      assert.equal(alert.dispatchStatus, "simulated_no_dispatch");
    }
  );
});

