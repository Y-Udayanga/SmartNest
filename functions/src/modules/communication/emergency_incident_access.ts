/**
 * Server-side nursery incident records and safety state access control.
 *
 * Implements emergency_alerts/{id} with author, nursery, affected classroom,
 * severity, event timestamps, unambiguous safety states, and immutable audit logs.
 * Enforces admin/staff-only activation and resolution, while filtering parent views
 * strictly by classroom and role.
 */

export interface VerifiedCaller {
  uid: string;
  role: "parent" | "teacher" | "admin";
  nurseryId: string;
}

export type EmergencyCategory =
  | "medical"
  | "fireEvacuation"
  | "severeWeather"
  | "securityConcern"
  | "generalSafety";

export type EmergencyAudience =
  | "allParents"
  | "allTeachers"
  | "classroomParents"
  | "classroomTeachers"
  | "everyone";

export type EmergencyStatus =
  | "draft"
  | "active"
  | "resolved"
  | "cancelled"
  | "activeDemo"
  | "resolvedDemo"
  | "cancelledDemo";

export type EmergencySeverity = "low" | "medium" | "high" | "critical";

export interface EmergencyAlertAuditEntry {
  action: "created" | "activated" | "resolved" | "cancelled";
  actorUid: string;
  actorRole: string;
  timestamp: string;
  note?: string;
}

export interface ScopedEmergencyAlert {
  id: string;
  nurseryId: string;
  title: string;
  description: string;
  category: EmergencyCategory;
  audience: EmergencyAudience;
  classroomId?: string | null;
  status: EmergencyStatus;
  severity: EmergencySeverity;
  createdAt: string;
  updatedAt: string;
  eventTimestamp: string;
  createdByUserId: string;
  safetyInstructions?: string | null;
  isSimulated: boolean;
  dispatchStatus: string;
  resolvedAt?: string | null;
  resolutionNote?: string | null;
  auditTrail: EmergencyAlertAuditEntry[];
}

export function isDraftStatus(status: EmergencyStatus): boolean {
  return status === "draft";
}

export function isActiveStatus(status: EmergencyStatus): boolean {
  return status === "active" || status === "activeDemo";
}

export function isResolvedStatus(status: EmergencyStatus): boolean {
  return status === "resolved" || status === "resolvedDemo";
}

export function isCancelledStatus(status: EmergencyStatus): boolean {
  return status === "cancelled" || status === "cancelledDemo";
}

export function verifyCallerFromClaims(
  claims: Record<string, unknown>
): VerifiedCaller {
  const uid = (claims.uid ?? claims.user_id ?? claims.sub) as string | undefined;
  const role = claims.role as string | undefined;
  const nurseryId = claims.nurseryId as string | undefined;

  if (!uid || typeof uid !== "string") {
    throw new Error("UNAUTHENTICATED: A verified Auth UID claim is required.");
  }
  if (!role || (role !== "parent" && role !== "teacher" && role !== "admin")) {
    throw new Error(
      "UNAUTHENTICATED: A verified role ('parent'|'teacher'|'admin') is required."
    );
  }
  if (!nurseryId || typeof nurseryId !== "string") {
    throw new Error("UNAUTHENTICATED: A verified nurseryId claim is required.");
  }

  return { uid, role, nurseryId };
}

/**
 * Validates and constructs an immutable new incident record.
 */
export function createEmergencyAlert(params: {
  caller: VerifiedCaller;
  alertInput: Partial<ScopedEmergencyAlert>;
  staffAssignedClassrooms?: string[];
}): ScopedEmergencyAlert {
  const { caller, alertInput, staffAssignedClassrooms = [] } = params;

  if (caller.role === "parent") {
    throw new Error(
      "PERMISSION_DENIED: Ordinary parents cannot create or publish emergency alerts."
    );
  }

  if (caller.role === "teacher") {
    if (!alertInput.classroomId) {
      throw new Error(
        "PERMISSION_DENIED: Teachers may only create emergency alerts for their assigned classrooms."
      );
    }
    if (!staffAssignedClassrooms.includes(alertInput.classroomId)) {
      throw new Error(
        "PERMISSION_DENIED: Teacher is not assigned to the affected classroom."
      );
    }
  }

  const now = new Date().toISOString();
  const alertId = alertInput.id || `alert_${caller.nurseryId}_${Date.now()}`;

  const initialAudit: EmergencyAlertAuditEntry = {
    action: "created",
    actorUid: caller.uid,
    actorRole: caller.role,
    timestamp: now,
  };

  return {
    id: alertId,
    nurseryId: caller.nurseryId,
    title: alertInput.title || "Emergency Alert",
    description: alertInput.description || "",
    category: alertInput.category || "generalSafety",
    audience: alertInput.audience || "everyone",
    classroomId: alertInput.classroomId ?? null,
    status: "draft",
    severity: alertInput.severity || "medium",
    createdAt: now,
    updatedAt: now,
    eventTimestamp: alertInput.eventTimestamp || now,
    createdByUserId: caller.uid,
    safetyInstructions: alertInput.safetyInstructions ?? null,
    isSimulated: true, // Development requirement: clearly label simulated events
    dispatchStatus: "simulated_no_dispatch", // Decoupled: never claim push/dispatch without confirmation
    resolvedAt: null,
    resolutionNote: null,
    auditTrail: [initialAudit],
  };
}

/**
 * Activates an existing incident record, verifying role privileges, valid status
 * transition, and audit trail immutability.
 */
export function activateEmergencyAlert(params: {
  caller: VerifiedCaller;
  existingAlert: ScopedEmergencyAlert;
  staffAssignedClassrooms?: string[];
  note?: string;
}): ScopedEmergencyAlert {
  const { caller, existingAlert, staffAssignedClassrooms = [], note } = params;

  if (caller.nurseryId !== existingAlert.nurseryId) {
    throw new Error("PERMISSION_DENIED: Caller belongs to a different nursery.");
  }

  if (caller.role === "parent") {
    throw new Error(
      "PERMISSION_DENIED: Ordinary parents cannot activate emergency alerts."
    );
  }

  if (caller.role === "teacher") {
    if (
      !existingAlert.classroomId ||
      !staffAssignedClassrooms.includes(existingAlert.classroomId)
    ) {
      throw new Error(
        "PERMISSION_DENIED: Teacher cannot activate alerts outside their assigned classrooms."
      );
    }
  }

  if (isResolvedStatus(existingAlert.status)) {
    throw new Error(
      "INVALID_TRANSITION: Cannot reactivate a resolved alert without formal audit justification."
    );
  }

  if (isCancelledStatus(existingAlert.status)) {
    throw new Error(
      "INVALID_TRANSITION: Cannot activate a cancelled emergency alert."
    );
  }

  const now = new Date().toISOString();
  const newAuditEntry: EmergencyAlertAuditEntry = {
    action: "activated",
    actorUid: caller.uid,
    actorRole: caller.role,
    timestamp: now,
    note,
  };

  assertAuditImmutability(existingAlert.auditTrail, [
    ...existingAlert.auditTrail,
    newAuditEntry,
  ]);

  return {
    ...existingAlert,
    status: "active",
    updatedAt: now,
    dispatchStatus: "simulated_no_dispatch",
    auditTrail: [...existingAlert.auditTrail, newAuditEntry],
  };
}

/**
 * Resolves an active incident record, enforcing that only authorized staff/admin
 * can resolve and recording an immutable resolution audit note.
 */
export function resolveEmergencyAlert(params: {
  caller: VerifiedCaller;
  existingAlert: ScopedEmergencyAlert;
  staffAssignedClassrooms?: string[];
  resolutionNote: string;
}): ScopedEmergencyAlert {
  const {
    caller,
    existingAlert,
    staffAssignedClassrooms = [],
    resolutionNote,
  } = params;

  if (caller.nurseryId !== existingAlert.nurseryId) {
    throw new Error("PERMISSION_DENIED: Caller belongs to a different nursery.");
  }

  if (caller.role === "parent") {
    throw new Error(
      "PERMISSION_DENIED: Ordinary parents cannot resolve emergency alerts."
    );
  }

  if (caller.role === "teacher") {
    if (
      !existingAlert.classroomId ||
      !staffAssignedClassrooms.includes(existingAlert.classroomId)
    ) {
      throw new Error(
        "PERMISSION_DENIED: Teacher cannot resolve alerts outside their assigned classrooms."
      );
    }
  }

  if (isDraftStatus(existingAlert.status)) {
    throw new Error(
      "INVALID_TRANSITION: Draft alerts must be activated before resolution."
    );
  }

  if (isCancelledStatus(existingAlert.status)) {
    throw new Error(
      "INVALID_TRANSITION: Cannot resolve an alert that has been cancelled."
    );
  }

  const now = new Date().toISOString();
  const newAuditEntry: EmergencyAlertAuditEntry = {
    action: "resolved",
    actorUid: caller.uid,
    actorRole: caller.role,
    timestamp: now,
    note: resolutionNote,
  };

  assertAuditImmutability(existingAlert.auditTrail, [
    ...existingAlert.auditTrail,
    newAuditEntry,
  ]);

  return {
    ...existingAlert,
    status: "resolved",
    resolvedAt: now,
    resolutionNote,
    updatedAt: now,
    auditTrail: [...existingAlert.auditTrail, newAuditEntry],
  };
}

/**
 * Cancels an incident record with an append-only audit entry.
 */
export function cancelEmergencyAlert(params: {
  caller: VerifiedCaller;
  existingAlert: ScopedEmergencyAlert;
  staffAssignedClassrooms?: string[];
  reason?: string;
}): ScopedEmergencyAlert {
  const { caller, existingAlert, staffAssignedClassrooms = [], reason } = params;

  if (caller.nurseryId !== existingAlert.nurseryId) {
    throw new Error("PERMISSION_DENIED: Caller belongs to a different nursery.");
  }

  if (caller.role === "parent") {
    throw new Error(
      "PERMISSION_DENIED: Ordinary parents cannot cancel emergency alerts."
    );
  }

  if (caller.role === "teacher") {
    if (
      !existingAlert.classroomId ||
      !staffAssignedClassrooms.includes(existingAlert.classroomId)
    ) {
      throw new Error(
        "PERMISSION_DENIED: Teacher cannot cancel alerts outside their assigned classrooms."
      );
    }
  }

  const now = new Date().toISOString();
  const newAuditEntry: EmergencyAlertAuditEntry = {
    action: "cancelled",
    actorUid: caller.uid,
    actorRole: caller.role,
    timestamp: now,
    note: reason,
  };

  assertAuditImmutability(existingAlert.auditTrail, [
    ...existingAlert.auditTrail,
    newAuditEntry,
  ]);

  return {
    ...existingAlert,
    status: "cancelled",
    updatedAt: now,
    auditTrail: [...existingAlert.auditTrail, newAuditEntry],
  };
}

/**
 * Asserts that historical audit records are preserved in exact order and content.
 */
export function assertAuditImmutability(
  previousTrail: EmergencyAlertAuditEntry[],
  newTrail: EmergencyAlertAuditEntry[]
): void {
  if (newTrail.length < previousTrail.length) {
    throw new Error("IMMUTABLE_AUDIT: Historical audit records cannot be deleted.");
  }

  for (let i = 0; i < previousTrail.length; i++) {
    const prev = previousTrail[i];
    const curr = newTrail[i];
    if (
      prev.action !== curr.action ||
      prev.actorUid !== curr.actorUid ||
      prev.actorRole !== curr.actorRole ||
      prev.timestamp !== curr.timestamp
    ) {
      throw new Error(
        "IMMUTABLE_AUDIT: Historical audit records cannot be mutated or overwritten."
      );
    }
  }
}

/**
 * Filters incident records strictly by caller role, nurseryId, and classroom scope.
 */
export function filterAlertsForCaller(params: {
  caller: VerifiedCaller;
  alerts: ScopedEmergencyAlert[];
  callerClassrooms?: string[];
}): ScopedEmergencyAlert[] {
  const { caller, alerts, callerClassrooms = [] } = params;

  return alerts.filter((alert) => {
    if (alert.nurseryId !== caller.nurseryId) {
      return false;
    }

    if (caller.role === "admin") {
      return true;
    }

    if (caller.role === "teacher") {
      if (isDraftStatus(alert.status)) {
        return alert.createdByUserId === caller.uid;
      }
      switch (alert.audience) {
        case "everyone":
        case "allTeachers":
          return true;
        case "classroomTeachers":
        case "classroomParents":
          return (
            alert.classroomId != null &&
            callerClassrooms.includes(alert.classroomId)
          );
        case "allParents":
          return false;
      }
    }

    if (caller.role === "parent") {
      if (isDraftStatus(alert.status)) {
        return false; // Ordinary parents never see drafts
      }
      switch (alert.audience) {
        case "everyone":
        case "allParents":
          return true;
        case "classroomParents":
          return (
            alert.classroomId != null &&
            callerClassrooms.includes(alert.classroomId)
          );
        case "allTeachers":
        case "classroomTeachers":
          return false;
      }
    }

    return false;
  });
}

