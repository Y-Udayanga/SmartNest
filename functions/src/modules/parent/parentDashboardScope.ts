export interface ParentDashboardActivityInput {
  publicationStatus: string | null;
  nurseryId: string | null;
  classId: string | null;
  studentIds: readonly string[];
  date: string | null;
}

export interface ParentDashboardAnnouncementInput {
  publicationStatus: string | null;
  nurseryId: string | null;
  audience: string | null;
  classroomIds: readonly string[];
}

export interface ParentDashboardEventInput {
  published: boolean;
  nurseryId: string | null;
  audience: string | null;
  classroomIds: readonly string[];
  startsAtMs: number | null;
}

function clean(value: string | null): string {
  return value?.trim() ?? '';
}

/** Published daily activity for one child, classroom, nursery, and day. */
export function keepParentActivity(
  input: ParentDashboardActivityInput,
  studentId: string,
  nurseryId: string,
  classroomId: string,
  dayKey: string,
): boolean {
  if (clean(input.publicationStatus) !== 'published') return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  if (!classroomId.trim() || clean(input.classId) !== classroomId.trim()) {
    return false;
  }
  if (!input.studentIds.includes(studentId.trim())) return false;
  return clean(input.date) === dayKey.trim();
}

/** Published parent, nursery-wide, or this-classroom announcement. */
export function keepParentAnnouncement(
  input: ParentDashboardAnnouncementInput,
  nurseryId: string,
  classroomId: string,
): boolean {
  if (clean(input.publicationStatus) !== 'published') return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  const audience = clean(input.audience);
  if (audience === 'parent' || audience === 'all') return true;
  if (audience !== 'classroom') return false;
  return (
    classroomId.trim().length > 0 &&
    input.classroomIds.includes(classroomId.trim())
  );
}

/** Published upcoming event visible to this classroom or the whole nursery. */
export function keepParentEvent(
  input: ParentDashboardEventInput,
  nurseryId: string,
  classroomId: string,
  startOfTodayMs: number,
): boolean {
  if (input.published !== true) return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  if (input.startsAtMs == null || input.startsAtMs < startOfTodayMs) return false;
  const classes = input.classroomIds;
  const audience = clean(input.audience);
  if (classes.length === 0) {
    return (
      audience === '' ||
      audience === 'all' ||
      audience === 'parent' ||
      audience === 'nursery'
    );
  }
  if (!classroomId.trim() || !classes.includes(classroomId.trim())) return false;
  return (
    audience === '' ||
    audience === 'all' ||
    audience === 'parent' ||
    audience === 'nursery' ||
    audience === 'classroom'
  );
}
