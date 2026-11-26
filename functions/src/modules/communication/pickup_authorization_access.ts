/**
 * Server-side authorized child pickup records and offline release verification control.
 *
 * Scopes pickup_authorizations/{id} and pickup_requests/{id} to student, guardian, and nursery.
 * Parents can request or revoke authorized contacts for their linked children;
 * only authorized nursery staff (admin or assigned teacher) can approve contacts after
 * an offline identity-verification process.
 */

export interface VerifiedCaller {
  uid: string;
  role: "parent" | "teacher" | "admin";
  nurseryId: string;
}

export type PickupRelationship =
  | "mother"
  | "father"
  | "grandparent"
  | "guardian"
  | "familyMember"
  | "otherApprovedAdult";

export type AuthorizationStatus =
  | "draft"
  | "pendingReview"
  | "approved"
  | "approvedDemo"
  | "expired"
  | "revoked";

export type PickupRequestStatus = "pending" | "reviewed" | "cancelled" | "expired";

export interface ScopedPickupContact {
  id: string;
  nurseryId: string;
  studentId: string;
  guardianUid: string;
  fullName: string;
  relationship: PickupRelationship;
  phoneNumber: string;
  avatarUrl?: string | null;
  startDate: string;
  expiresAt?: string | null;
  notes?: string | null;
  status: AuthorizationStatus;
  reviewedBy?: string | null;
  reviewedAt?: string | null;
  reviewNotes?: string | null;
  revokedAt?: string | null;
  revokedBy?: string | null;
  verificationMethod: string;
  updatedAt: string;
}

export interface ScopedPickupRequest {
  id: string;
  nurseryId: string;
  studentId: string;
  contactId: string;
  guardianUid: string;
  plannedPickup: string;
  note?: string | null;
  status: PickupRequestStatus;
  createdAt: string;
  reviewedBy?: string | null;
  reviewedAt?: string | null;
  reviewNotes?: string | null;
  expiresAt?: string | null;
}

export function isContactExpired(contact: ScopedPickupContact, now = new Date()): boolean {
  if (contact.status === "expired") return true;
  if (!contact.expiresAt) return false;
  return new Date(contact.expiresAt).getTime() < now.getTime();
}

export function isContactApprovedAndValid(contact: ScopedPickupContact, now = new Date()): boolean {
  const isApproved =
    contact.status === "approved" || contact.status === "approvedDemo";
  return isApproved && !isContactExpired(contact, now) && contact.status !== "revoked";
}

/**
 * Registers a new pickup authorization request initiated by a parent or admin.
 */
export function createPickupContactRequest(params: {
  caller: VerifiedCaller;
  studentId: string;
  fullName: string;
  relationship: PickupRelationship;
  phoneNumber: string;
  parentLinkedStudents?: string[];
  expiresAt?: string | null;
  notes?: string | null;
  avatarUrl?: string | null;
}): ScopedPickupContact {
  const {
    caller,
    studentId,
    fullName,
    relationship,
    phoneNumber,
    parentLinkedStudents = [],
    expiresAt,
    notes,
    avatarUrl,
  } = params;

  if (caller.role === "parent") {
    if (!parentLinkedStudents.includes(studentId)) {
      throw new Error(
        "PERMISSION_DENIED: Parent is not authorized for this student (wrong guardian)."
      );
    }
  } else if (caller.role !== "admin") {
    throw new Error(
      "PERMISSION_DENIED: Only linked parents and nursery admins may register new pickup contacts."
    );
  }

  const now = new Date().toISOString();
  const contactId = `auth_${caller.nurseryId}_${studentId}_${Date.now()}`;

  return {
    id: contactId,
    nurseryId: caller.nurseryId,
    studentId,
    guardianUid: caller.uid,
    fullName,
    relationship,
    phoneNumber,
    avatarUrl: avatarUrl ?? null,
    startDate: now,
    expiresAt: expiresAt ?? null,
    notes: notes ?? null,
    status: "pendingReview", // Parents cannot self-approve
    reviewedBy: null,
    reviewedAt: null,
    reviewNotes: null,
    revokedAt: null,
    revokedBy: null,
    verificationMethod: "offline_in_person_id",
    updatedAt: now,
  };
}

/**
 * Approves an authorized pickup contact after mandatory offline identity verification.
 */
export function approvePickupContact(params: {
  caller: VerifiedCaller;
  contact: ScopedPickupContact;
  studentClassroomId?: string | null;
  staffAssignedClassrooms?: string[];
  reviewNotes: string;
  verificationMethod?: string;
}): ScopedPickupContact {
  const {
    caller,
    contact,
    studentClassroomId,
    staffAssignedClassrooms = [],
    reviewNotes,
    verificationMethod = "offline_in_person_id",
  } = params;

  if (caller.nurseryId !== contact.nurseryId) {
    throw new Error(
      "PERMISSION_DENIED: Caller belongs to a different nursery (wrong nursery)."
    );
  }

  if (caller.role === "parent") {
    throw new Error(
      "PERMISSION_DENIED: Ordinary parents cannot approve pickup authorizations. Staff review required."
    );
  }

  if (caller.role === "teacher") {
    if (
      !studentClassroomId ||
      !staffAssignedClassrooms.includes(studentClassroomId)
    ) {
      throw new Error(
        "PERMISSION_DENIED: Teacher is not assigned to the student's classroom."
      );
    }
  }

  if (isContactExpired(contact)) {
    throw new Error(
      "EXPIRED_CONTACT: Cannot approve an expired contact authorization."
    );
  }

  if (contact.status === "revoked") {
    throw new Error(
      "INVALID_OPERATION: Cannot approve a revoked contact authorization."
    );
  }

  if (!reviewNotes || reviewNotes.trim().length === 0) {
    throw new Error(
      "INVALID_ARGUMENT: Offline identity verification notes are required before approval."
    );
  }

  const now = new Date().toISOString();

  return {
    ...contact,
    status: "approved",
    reviewedBy: caller.uid,
    reviewedAt: now,
    reviewNotes,
    verificationMethod,
    updatedAt: now,
  };
}

/**
 * Revokes an authorized pickup contact.
 */
export function revokePickupContact(params: {
  caller: VerifiedCaller;
  contact: ScopedPickupContact;
  parentLinkedStudents?: string[];
  studentClassroomId?: string | null;
  staffAssignedClassrooms?: string[];
  reason?: string;
}): ScopedPickupContact {
  const {
    caller,
    contact,
    parentLinkedStudents = [],
    studentClassroomId,
    staffAssignedClassrooms = [],
    reason,
  } = params;

  if (caller.nurseryId !== contact.nurseryId) {
    throw new Error(
      "PERMISSION_DENIED: Caller belongs to a different nursery (wrong nursery)."
    );
  }

  if (caller.role === "parent") {
    if (!parentLinkedStudents.includes(contact.studentId)) {
      throw new Error(
        "PERMISSION_DENIED: Parent is not authorized for this student (wrong guardian)."
      );
    }
  } else if (caller.role === "teacher") {
    if (
      !studentClassroomId ||
      !staffAssignedClassrooms.includes(studentClassroomId)
    ) {
      throw new Error(
        "PERMISSION_DENIED: Teacher is not assigned to the student's classroom."
      );
    }
  }

  const now = new Date().toISOString();
  const updatedNotes = reason
    ? `${contact.notes ?? ""}\nRevocation reason: ${reason}`.trim()
    : contact.notes;

  return {
    ...contact,
    status: "revoked",
    revokedAt: now,
    revokedBy: caller.uid,
    notes: updatedNotes,
    updatedAt: now,
  };
}

/**
 * Creates a scheduled pickup request using an approved, valid pickup contact.
 */
export function createPickupScheduleRequest(params: {
  caller: VerifiedCaller;
  contact: ScopedPickupContact;
  studentId: string;
  plannedPickup: string;
  parentLinkedStudents?: string[];
  note?: string;
}): ScopedPickupRequest {
  const {
    caller,
    contact,
    studentId,
    plannedPickup,
    parentLinkedStudents = [],
    note,
  } = params;

  if (caller.nurseryId !== contact.nurseryId) {
    throw new Error(
      "PERMISSION_DENIED: Contact belongs to a different nursery (wrong nursery)."
    );
  }

  if (caller.role === "parent") {
    if (!parentLinkedStudents.includes(studentId)) {
      throw new Error(
        "PERMISSION_DENIED: Parent is not authorized for this student (wrong guardian)."
      );
    }
  }

  if (contact.studentId !== studentId) {
    throw new Error(
      "INVALID_OPERATION: Contact does not belong to the requested student."
    );
  }

  if (!isContactApprovedAndValid(contact)) {
    if (isContactExpired(contact)) {
      throw new Error(
        "EXPIRED_CONTACT: The pickup contact has expired and cannot be scheduled."
      );
    }
    if (contact.status === "revoked") {
      throw new Error(
        "INVALID_OPERATION: The pickup contact is revoked and cannot be scheduled."
      );
    }
    throw new Error(
      "INVALID_OPERATION: The pickup contact is pending review and not yet approved."
    );
  }

  const now = new Date().toISOString();
  const requestId = `req_${caller.nurseryId}_${studentId}_${Date.now()}`;

  return {
    id: requestId,
    nurseryId: caller.nurseryId,
    studentId,
    contactId: contact.id,
    guardianUid: caller.uid,
    plannedPickup,
    note: note ?? null,
    status: "pending",
    createdAt: now,
  };
}

