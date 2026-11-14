export interface ParentChildAccessInput {
  callerUid: string | null;
  claimRole: string | null;
  claimNurseryId: string | null;
  userNurseryId: string | null;
  linkedStudentIds: readonly string[];
  studentId: string;
  guardianUids: readonly string[];
  studentNurseryId: string;
}

export type ParentChildAccessDecision = 'allow' | 'deny';

/**
 * Server-side twin of the Flutter parent child check.
 * Privileged callables must use this before reading a student. The Firestore
 * role field is intentionally not an input.
 */
export function decideParentChildRead(
  input: ParentChildAccessInput,
): ParentChildAccessDecision {
  const callerUid = input.callerUid?.trim() ?? '';
  if (!callerUid) return 'deny';

  const claimRole = input.claimRole?.trim() ?? '';
  if (claimRole && claimRole !== 'parent') return 'deny';

  const claimNursery = input.claimNurseryId?.trim() ?? '';
  const userNursery = input.userNurseryId?.trim() ?? '';
  if (claimNursery && userNursery && claimNursery !== userNursery) return 'deny';

  const studentId = input.studentId.trim();
  if (!studentId || !input.linkedStudentIds.includes(studentId)) return 'deny';
  if (!input.guardianUids.includes(callerUid)) return 'deny';

  const studentNursery = input.studentNurseryId.trim();
  if (!studentNursery) return 'deny';
  if (userNursery && userNursery !== studentNursery) return 'deny';

  return 'allow';
}
