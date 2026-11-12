import * as admin from 'firebase-admin';

export type UserRole = 'parent' | 'teacher' | 'admin';

export interface SmartNestCustomClaims {
  role: UserRole;
  nurseryId: string;
  verifiedAt: number;
  assignedClassroomIds?: string[];
}

export interface SetUserRoleRequest {
  targetUid: string;
  role: UserRole;
  nurseryId: string;
  assignedClassroomIds?: string[];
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

  // 4. Build trusted custom claims
  const customClaims: SmartNestCustomClaims = {
    role: request.role,
    nurseryId: request.nurseryId.trim(),
    verifiedAt: Date.now(),
    assignedClassroomIds: request.assignedClassroomIds || [],
  };

  // 5. Commit claims to Firebase Auth token
  await auth.setCustomUserClaims(request.targetUid, customClaims);

  // 6. Update server-maintained mirror in Firestore users/{uid}
  const userRef = firestore.collection('users').doc(request.targetUid);
  await userRef.set(
    {
      role: request.role,
      nurseryId: request.nurseryId.trim(),
      assignedClassroomIds: request.assignedClassroomIds || [],
      accountStatus: 'Active',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    },
    { merge: true }
  );

  return {
    success: true,
    message: `Role "${request.role}" successfully assigned to user ${request.targetUid} for nursery ${request.nurseryId}.`,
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

