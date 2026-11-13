export interface ParentHistoryActivityInput {
  publicationStatus: string | null;
  visibility: string | null;
  nurseryId: string | null;
  studentIds: readonly string[];
  date: string | null;
}

export interface ParentHistoryAttendanceInput {
  studentId: string | null;
  nurseryId: string | null;
  status: string | null;
  date: string | null;
}

function clean(value: string | null): string {
  return value?.trim() ?? '';
}

/** Published, or explicitly shared with parents. Drafts stay hidden. */
export function keepParentHistoryActivity(
  input: ParentHistoryActivityInput,
  studentId: string,
  nurseryId: string,
  startDay: string,
  endDay: string,
): boolean {
  const published = clean(input.publicationStatus) === 'published';
  const shared = clean(input.visibility) === 'parent';
  if (!published && !shared) return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  if (!input.studentIds.includes(studentId.trim())) return false;
  const day = clean(input.date);
  return day >= startDay && day <= endDay;
}

/** Absent and unmarked are different. Unknown status is not a record. */
export function parentHistoryStatus(
  status: string | null,
): 'present' | 'late' | 'absent' | 'excused' | 'unmarked' | null {
  switch (clean(status)) {
    case 'present':
      return 'present';
    case 'late':
    case 'lateArrival':
    case 'late_arrival':
      return 'late';
    case 'absent':
      return 'absent';
    case 'excused':
      return 'excused';
    case 'unmarked':
      return 'unmarked';
    default:
      return null;
  }
}

export function keepParentHistoryAttendance(
  input: ParentHistoryAttendanceInput,
  studentId: string,
  nurseryId: string,
  startDay: string,
  endDay: string,
): boolean {
  if (parentHistoryStatus(input.status) == null) return false;
  if (clean(input.studentId) !== studentId.trim()) return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  const day = clean(input.date);
  return day >= startDay && day <= endDay;
}
