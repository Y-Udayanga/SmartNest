export interface ParentObservationInput {
  nurseryId: string | null;
  studentId: string | null;
  reviewStatus: string | null;
  isDraft: boolean | null;
  visibility: string | null;
  isParentVisible: boolean | null;
  classId: string | null;
}

export interface ParentReportInput {
  nurseryId: string | null;
  studentId: string | null;
  publicationStatus: string | null;
  visibility: string | null;
}

function clean(value: string | null): string {
  return value?.trim() ?? '';
}

/** Drafts and private notes are not part of the parent summary. */
export function keepParentObservation(
  input: ParentObservationInput,
  studentId: string,
  nurseryId: string,
  classroomId: string,
): boolean {
  if (clean(input.reviewStatus) !== 'published') return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  if (clean(input.studentId) !== studentId.trim()) return false;
  if (input.isDraft === true) return false;
  if (clean(input.visibility) === 'private') return false;
  if (input.isParentVisible === false) return false;
  const classId = clean(input.classId);
  if (classId && classroomId.trim() && classId !== classroomId.trim()) return false;
  return true;
}

export function keepParentDevelopmentReport(
  input: ParentReportInput,
  studentId: string,
  nurseryId: string,
): boolean {
  if (clean(input.publicationStatus) !== 'published') return false;
  if (clean(input.visibility) === 'private') return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  return clean(input.studentId) === studentId.trim();
}
