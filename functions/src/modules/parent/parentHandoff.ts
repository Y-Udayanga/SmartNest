import { decideParentChildRead } from './parentChildAccess.ts';

export interface ParentHandoffAccount {
  uid: string;
  nurseryId: string;
  linkedStudentIds: readonly string[];
}

/** Linked guardian with a parent claim. An unrelated account is denied. */
export function parentCanReadStudent(
  account: ParentHandoffAccount,
  studentId: string,
  guardianUids: readonly string[],
  studentNurseryId: string,
): boolean {
  return (
    decideParentChildRead({
      callerUid: account.uid,
      claimRole: 'parent',
      claimNurseryId: account.nurseryId,
      userNurseryId: account.nurseryId,
      linkedStudentIds: account.linkedStudentIds,
      studentId,
      guardianUids,
      studentNurseryId,
    }) === 'allow'
  );
}
