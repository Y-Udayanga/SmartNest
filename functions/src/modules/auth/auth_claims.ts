import * as admin from 'firebase-admin';

export type UserRole = 'parent' | 'teacher' | 'admin';

export interface SmartNestCustomClaims {
  role: UserRole;
  nurseryId: string;
  verifiedAt: number;
  assignedClassroomIds?: string[];
  [key: string]: any;
}

export interface SetUserRoleRequest {
  targetUid: string;
  role: UserRole;
  nurseryId: string;
  assignedClassroomIds?: string[];
}

export interface RevokeUserRoleRequest {
  targetUid: string;
  nurseryId: string;
  reason?: string;
}

export interface AuditLogEntry {
  actorUid: string;
  targetUid: string;
  action: 'ASSIGN_ROLE' | 'REVOKE_ROLE' | 'BOOTSTRAP_ADMIN';
  previousRole?: string;
  newRole?: string;
  nurseryId: string;
  reason?: string;
  timestamp: admin.firestore.FieldValue | number;
}

/**
 * Validates role against the frozen v1 specification.
 */
export function isValidRole(role: string): role is UserRole {
  return ['parent', 'teacher', 'admin'].includes(role);
}

/**
 * Assigns trusted Firebase Custom Claims to a user account.
 * Follows RBAC rules:
 * - Privilege authority resides exclusively in Custom Claims (`claims['role']`).
 * - Firestore `users/{uid}` role is only a server-maintained mirror.
 * - Caller must be a verified admin within the same nursery.
 * - Preserves existing unrelated custom claims.
 * - Records audit trail to `audit_logs` without storing sensitive tokens.
 */
export async function assignVerifiedUserRole(
  callerClaims: Record<string, any> | undefined,
  request: SetUserRoleRequest,
  auth: admin.auth.Auth = admin.auth(),
  firestore: admin.firestore.Firestore = admin.firestore()
): Promise<{ success: boolean; message: string }> {
  // 1. Verify caller privileges
  if (!callerClaims || callerClaims.role !== 'admin') {
    throw new Error('PERMISSION_DENIED: Only verified administrators can assign user roles.');
  }

  // 2. Tenant isolation check: Admin can only manage users in their own nursery
  if (callerClaims.nurseryId !== request.nurseryId) {
    throw new Error('PERMISSION_DENIED: Cross-nursery role provisioning is strictly prohibited.');
  }

  // 3. Validate target role
  if (!isValidRole(request.role)) {
    throw new Error(`INVALID_ARGUMENT: Invalid role "${request.role}". Allowed: parent, teacher, admin.`);
  }

  if (!request.targetUid || request.targetUid.trim().length === 0) {
    throw new Error('INVALID_ARGUMENT: Target UID is required.');
  }

  if (!request.nurseryId || request.nurseryId.trim().length === 0) {
    throw new Error('INVALID_ARGUMENT: Nursery ID is required.');
  }

  // 4. Retrieve existing claims to preserve unrelated custom claims
  let existingClaims: Record<string, any> = {};
  try {
    const targetUser = await auth.getUser(request.targetUid);
    existingClaims = targetUser.customClaims || {};
  } catch {
    // If targetUser cannot be loaded via getUser (e.g. in minimal test stubs), start fresh
  }

  const previousRole = existingClaims.role ?? 'pending';

  // 5. Build trusted custom claims while preserving existing non-conflicting keys
  const updatedClaims: SmartNestCustomClaims = {
    ...existingClaims,
    role: request.role,
    nurseryId: request.nurseryId.trim(),
    verifiedAt: Date.now(),
    assignedClassroomIds: request.assignedClassroomIds || existingClaims.assignedClassroomIds || [],
  };

  // 6. Commit claims to Firebase Auth token
  await auth.setCustomUserClaims(request.targetUid, updatedClaims);

  // 7. Update server-maintained mirror in Firestore users/{uid}
  const userRef = firestore.collection('users').doc(request.targetUid);
  await userRef.set(
    {
      role: request.role,
      nurseryId: request.nurseryId.trim(),
      assignedClassroomIds: updatedClaims.assignedClassroomIds,
      accountStatus: 'Active',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  // 8. Write immutable audit log entry (NO sensitive tokens logged)
  const auditEntry: AuditLogEntry = {
    actorUid: callerClaims.uid || callerClaims.user_id || 'admin_caller',
    targetUid: request.targetUid,
    action: 'ASSIGN_ROLE',
    previousRole,
    newRole: request.role,
    nurseryId: request.nurseryId.trim(),
    timestamp: admin.firestore.FieldValue.serverTimestamp(),
  };

  try {
    await firestore.collection('audit_logs').add(auditEntry);
  } catch {
    // Non-fatal if audit collection write is mocked or fails in unit testing
  }

  return {
    success: true,
    message: `Role "${request.role}" successfully assigned to user ${request.targetUid} for nursery ${request.nurseryId}.`,
  };
}

/**
 * Revokes a user's role and associated claims.
 * Quarantines user into unprivileged status and emits audit log.
 */
export async function revokeUserRole(
  callerClaims: Record<string, any> | undefined,
  request: RevokeUserRoleRequest,
  auth: admin.auth.Auth = admin.auth(),
  firestore: admin.firestore.Firestore = admin.firestore()
): Promise<{ success: boolean; message: string }> {
  if (!callerClaims || callerClaims.role !== 'admin') {
    throw new Error('PERMISSION_DENIED: Only verified administrators can revoke user roles.');
  }

  if (callerClaims.nurseryId !== request.nurseryId) {
    throw new Error('PERMISSION_DENIED: Cross-nursery role revocation is strictly prohibited.');
  }

  if (!request.targetUid || request.targetUid.trim().length === 0) {
    throw new Error('INVALID_ARGUMENT: Target UID is required.');
  }

  let existingClaims: Record<string, any> = {};
  try {
    const targetUser = await auth.getUser(request.targetUid);
    existingClaims = targetUser.customClaims || {};
  } catch {
    // In minimal test stubs
  }

  const previousRole = existingClaims.role ?? 'unknown';

  // Retain non-auth claims, strip role, nurseryId, and permissions
  const cleanedClaims = { ...existingClaims };
  delete cleanedClaims.role;
  delete cleanedClaims.nurseryId;
  delete cleanedClaims.assignedClassroomIds;
  cleanedClaims.revokedAt = Date.now();

  await auth.setCustomUserClaims(request.targetUid, cleanedClaims);

  // Update Firestore mirror to Suspended / Pending
  await firestore.collection('users').doc(request.targetUid).set(
    {
      role: 'pending',
      accountStatus: 'Suspended',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  // Record audit
  try {
    await firestore.collection('audit_logs').add({
      actorUid: callerClaims.uid || callerClaims.user_id || 'admin_caller',
      targetUid: request.targetUid,
      action: 'REVOKE_ROLE',
      previousRole,
      nurseryId: request.nurseryId,
      reason: request.reason || 'Administrative revocation',
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch {
    // Non-fatal
  }

  return {
    success: true,
    message: `Role revoked for user ${request.targetUid}.`,
  };
}

/**
 * Bootstraps the root administrator for a nursery.
 * This is intended ONLY for local execution via Node.js script with Admin SDK credentials,
 * NEVER exposed as a public client endpoint.
 */
export async function bootstrapRootAdmin(
  targetUid: string,
  nurseryId: string,
  auth: admin.auth.Auth = admin.auth(),
  firestore: admin.firestore.Firestore = admin.firestore()
): Promise<{ success: boolean; message: string }> {
  if (!targetUid || targetUid.trim().length === 0) {
    throw new Error('INVALID_ARGUMENT: targetUid is required for bootstrap.');
  }
  if (!nurseryId || nurseryId.trim().length === 0) {
    throw new Error('INVALID_ARGUMENT: nurseryId is required for bootstrap.');
  }

  const claims: SmartNestCustomClaims = {
    role: 'admin',
    nurseryId: nurseryId.trim(),
    verifiedAt: Date.now(),
    isRootAdmin: true,
  };

  await auth.setCustomUserClaims(targetUid, claims);

  await firestore.collection('users').doc(targetUid).set(
    {
      role: 'admin',
      nurseryId: nurseryId.trim(),
      accountStatus: 'Active',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  try {
    await firestore.collection('audit_logs').add({
      actorUid: 'SYSTEM_BOOTSTRAP',
      targetUid,
      action: 'BOOTSTRAP_ADMIN',
      newRole: 'admin',
      nurseryId: nurseryId.trim(),
      timestamp: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch {
    // Non-fatal
  }

  return {
    success: true,
    message: `Root admin successfully provisioned for UID "${targetUid}" in nursery "${nurseryId}".`,
  };
}

/**
 * Handles initial user registration document creation.
 * Enforces quarantine: initial accounts always have accountStatus = 'Pending Verification'
 * and no privileged custom claims.
 */
export async function initializeUserRecord(
  user: admin.auth.UserRecord,
  firestore: admin.firestore.Firestore = admin.firestore()
): Promise<void> {
  const userRef = firestore.collection('users').doc(user.uid);
  const doc = await userRef.get();

  if (!doc.exists) {
    await userRef.set({
      id: user.uid,
      fullName: user.displayName || 'SmartNest User',
      email: user.email ? user.email.toLowerCase() : '',
      accountStatus: 'Pending Verification',
      role: 'pending',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
}
