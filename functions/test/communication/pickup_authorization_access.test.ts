import test from "node:test";
import assert from "node:assert/strict";
import {
  createPickupContactRequest,
  approvePickupContact,
  revokePickupContact,
  createPickupScheduleRequest,
  isContactExpired,
  VerifiedCaller,
  ScopedPickupContact,
} from "../../src/modules/communication/pickup_authorization_access.js";

const nurseryA = "nursery_1";
const nurseryB = "nursery_2";

const adminCallerA: VerifiedCaller = {
  uid: "admin_a",
  role: "admin",
  nurseryId: nurseryA,
};

const teacherCallerA: VerifiedCaller = {
  uid: "teacher_a",
  role: "teacher",
  nurseryId: nurseryA,
};

const parentCallerA: VerifiedCaller = {
  uid: "parent_a",
  role: "parent",
  nurseryId: nurseryA,
};

const parentCallerB: VerifiedCaller = {
  uid: "parent_b",
  role: "parent",
  nurseryId: nurseryA,
};

test("communication pickup authorization and release verification", async (t) => {
  await t.test("rejects pickup contact creation by wrong guardian", () => {
    assert.throws(
      () => {
        createPickupContactRequest({
          caller: parentCallerA,
          studentId: "student_unrelated",
          fullName: "Grandma Jane",
          relationship: "grandparent",
          phoneNumber: "+1-555-0199",
          parentLinkedStudents: ["student_1"], // parentA only has student_1
        });
      },
      /PERMISSION_DENIED.*wrong guardian/
    );
  });

  await t.test("rejects unauthorized approval by parent or unassigned staff", () => {
    const contact = createPickupContactRequest({
      caller: parentCallerA,
      studentId: "student_1",
      fullName: "Uncle Bob",
      relationship: "familyMember",
      phoneNumber: "+1-555-0188",
      parentLinkedStudents: ["student_1"],
    });

    assert.equal(contact.status, "pendingReview");

    // Parent attempts to self-approve
    assert.throws(
      () => {
        approvePickupContact({
          caller: parentCallerA,
          contact,
          reviewNotes: "Parent self approval",
        });
      },
      /PERMISSION_DENIED.*Ordinary parents cannot approve/
    );

    // Unassigned teacher attempts to approve (student in class_1, teacher assigned to class_2)
    assert.throws(
      () => {
        approvePickupContact({
          caller: teacherCallerA,
          contact,
          studentClassroomId: "class_1",
          staffAssignedClassrooms: ["class_2"],
          reviewNotes: "In-person ID checked",
        });
      },
      /PERMISSION_DENIED.*Teacher is not assigned/
    );
  });

  await t.test("rejects approval or operation from wrong nursery", () => {
    const contact = createPickupContactRequest({
      caller: parentCallerA,
      studentId: "student_1",
      fullName: "Aunt Sarah",
      relationship: "familyMember",
      phoneNumber: "+1-555-0177",
      parentLinkedStudents: ["student_1"],
    });

    const adminNurseryB: VerifiedCaller = {
      uid: "admin_b",
      role: "admin",
      nurseryId: nurseryB,
    };

    assert.throws(
      () => {
        approvePickupContact({
          caller: adminNurseryB,
          contact,
          reviewNotes: "Checked ID across nurseries",
        });
      },
      /PERMISSION_DENIED.*wrong nursery/
    );
  });

  await t.test("enforces offline identity review metadata on approval", () => {
    const contact = createPickupContactRequest({
      caller: parentCallerA,
      studentId: "student_1",
      fullName: "Grandpa Bill",
      relationship: "grandparent",
      phoneNumber: "+1-555-0166",
      parentLinkedStudents: ["student_1"],
    });

    // Blank review notes rejected
    assert.throws(
      () => {
        approvePickupContact({
          caller: teacherCallerA,
          contact,
          studentClassroomId: "class_1",
          staffAssignedClassrooms: ["class_1"],
          reviewNotes: "   ",
        });
      },
      /INVALID_ARGUMENT.*Offline identity verification notes are required/
    );

    // Proper offline review succeeds
    const approved = approvePickupContact({
      caller: teacherCallerA,
      contact,
      studentClassroomId: "class_1",
      staffAssignedClassrooms: ["class_1"],
      reviewNotes: "Driver license #DL99482 verified in-person at front desk.",
      verificationMethod: "offline_in_person_id",
    });

    assert.equal(approved.status, "approved");
    assert.equal(approved.reviewedBy, teacherCallerA.uid);
    assert.ok(approved.reviewedAt);
    assert.equal(approved.verificationMethod, "offline_in_person_id");
  });

  await t.test("enforces contact expiry and rejects scheduling expired contact", () => {
    const pastDate = new Date(Date.now() - 3600 * 1000).toISOString();
    const futureDate = new Date(Date.now() + 3600 * 1000 * 48).toISOString();

    const expiredContact: ScopedPickupContact = {
      id: "auth_exp_1",
      nurseryId: nurseryA,
      studentId: "student_1",
      guardianUid: parentCallerA.uid,
      fullName: "Temporary Neighbor",
      relationship: "otherApprovedAdult",
      phoneNumber: "+1-555-0155",
      startDate: new Date(Date.now() - 7200 * 1000).toISOString(),
      expiresAt: pastDate,
      status: "pendingReview",
      verificationMethod: "offline_in_person_id",
      updatedAt: pastDate,
    };

    assert.equal(isContactExpired(expiredContact), true);

    // Cannot approve an already expired contact
    assert.throws(
      () => {
        approvePickupContact({
          caller: adminCallerA,
          contact: expiredContact,
          reviewNotes: "Checked",
        });
      },
      /EXPIRED_CONTACT.*Cannot approve an expired contact/
    );

    // Approved contact that subsequently expired cannot be scheduled
    const expiredApprovedContact: ScopedPickupContact = {
      ...expiredContact,
      status: "approved",
      reviewedBy: adminCallerA.uid,
      reviewedAt: pastDate,
    };

    assert.throws(
      () => {
        createPickupScheduleRequest({
          caller: parentCallerA,
          contact: expiredApprovedContact,
          studentId: "student_1",
          plannedPickup: futureDate,
          parentLinkedStudents: ["student_1"],
        });
      },
      /EXPIRED_CONTACT.*expired and cannot be scheduled/
    );
  });

  await t.test("allows revocation by guardian and blocks scheduling revoked contact", () => {
    const approvedContact: ScopedPickupContact = {
      id: "auth_valid_1",
      nurseryId: nurseryA,
      studentId: "student_1",
      guardianUid: parentCallerA.uid,
      fullName: "Babysitter Alex",
      relationship: "otherApprovedAdult",
      phoneNumber: "+1-555-0144",
      startDate: new Date().toISOString(),
      expiresAt: new Date(Date.now() + 86400 * 1000 * 30).toISOString(),
      status: "approved",
      reviewedBy: adminCallerA.uid,
      reviewedAt: new Date().toISOString(),
      verificationMethod: "offline_in_person_id",
      updatedAt: new Date().toISOString(),
    };

    // Unrelated parent cannot revoke Alex
    assert.throws(
      () => {
        revokePickupContact({
          caller: parentCallerB,
          contact: approvedContact,
          parentLinkedStudents: ["student_2"], // parentB has student_2, not student_1
          reason: "Unauthorized attempt",
        });
      },
      /PERMISSION_DENIED.*wrong guardian/
    );

    // Linked guardian revokes Alex
    const revoked = revokePickupContact({
      caller: parentCallerA,
      contact: approvedContact,
      parentLinkedStudents: ["student_1"],
      reason: "No longer employed",
    });

    assert.equal(revoked.status, "revoked");
    assert.equal(revoked.revokedBy, parentCallerA.uid);
    assert.ok(revoked.revokedAt);

    // Cannot schedule pickup with revoked contact
    assert.throws(
      () => {
        createPickupScheduleRequest({
          caller: parentCallerA,
          contact: revoked,
          studentId: "student_1",
          plannedPickup: new Date(Date.now() + 3600 * 1000).toISOString(),
          parentLinkedStudents: ["student_1"],
        });
      },
      /INVALID_OPERATION.*revoked and cannot be scheduled/
    );
  });
});

