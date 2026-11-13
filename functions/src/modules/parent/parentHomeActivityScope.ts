export interface ParentHomeSuggestionInput {
  publicationStatus: string | null;
  nurseryId: string | null;
  source: string | null;
  reviewStatus: string | null;
  studentIds: readonly string[] | null;
  targetChildId: string | null;
}

export interface ParentHomeProgressInput {
  activityId: string | null;
  studentId: string | null;
  nurseryId: string | null;
  favorite: boolean | null;
  completed: boolean | null;
}

function clean(value: string | null): string {
  return value?.trim() ?? '';
}

/** Published staff lesson, or an AI result that has been approved. */
export function keepParentHomeSuggestion(
  input: ParentHomeSuggestionInput,
  studentId: string,
  nurseryId: string,
): boolean {
  if (clean(input.publicationStatus) !== 'published') return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  const source = clean(input.source);
  if (source === 'ai' && clean(input.reviewStatus) !== 'approved') return false;
  if (source !== 'staff' && source !== 'ai') return false;
  const target = clean(input.targetChildId);
  if (target && target !== studentId.trim()) return false;
  if (input.studentIds == null || input.studentIds.length === 0) return true;
  return input.studentIds.includes(studentId.trim());
}

/** Progress belongs to one parent and one linked student. */
export function keepParentHomeProgress(
  input: ParentHomeProgressInput,
  activityId: string,
  studentId: string,
  nurseryId: string,
  ownerUid: string,
  callerUid: string,
): boolean {
  if (clean(ownerUid) !== clean(callerUid)) return false;
  if (clean(input.activityId) !== activityId.trim()) return false;
  if (clean(input.studentId) !== studentId.trim()) return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  if (typeof input.favorite !== 'boolean') return false;
  if (typeof input.completed !== 'boolean') return false;
  return true;
}
