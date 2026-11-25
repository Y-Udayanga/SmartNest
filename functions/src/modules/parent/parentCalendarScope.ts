export interface ParentCalendarEventInput {
  published: boolean | null;
  nurseryId: string | null;
  audience: string | null;
  classroomIds: readonly string[] | null;
  startsAtMillis: number | null;
}

export interface ParentCalendarAnnouncementInput {
  publicationStatus: string | null;
  visibility: string | null;
  nurseryId: string | null;
  audience: string | null;
  classroomIds: readonly string[] | null;
}

export interface ParentEventRsvpInput {
  eventId: string | null;
  uid: string | null;
  studentId: string | null;
  nurseryId: string | null;
  status: string | null;
}

function clean(value: string | null): string {
  return value?.trim() ?? '';
}

const parentAudiences = new Set(['parent', 'all', 'nursery']);

/** Published event inside the Colombo month for this nursery or classroom. */
export function keepParentCalendarEvent(
  input: ParentCalendarEventInput,
  nurseryId: string,
  classroomId: string,
  monthStartMillis: number,
  monthEndMillis: number,
): boolean {
  if (input.published !== true) return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  if (
    input.startsAtMillis == null ||
    input.startsAtMillis < monthStartMillis ||
    input.startsAtMillis >= monthEndMillis
  ) {
    return false;
  }
  const audience = clean(input.audience);
  if (audience === 'teacher' || audience === 'staff' || audience === 'admin') {
    return false;
  }
  const classes = input.classroomIds ?? [];
  if (classes.length === 0) {
    return audience === '' || parentAudiences.has(audience);
  }
  if (!classroomId.trim() || !classes.includes(classroomId.trim())) return false;
  return audience === '' || parentAudiences.has(audience) || audience === 'classroom';
}

/** Published parent, nursery-wide, or this classroom notice. Private is denied. */
export function keepParentCalendarAnnouncement(
  input: ParentCalendarAnnouncementInput,
  nurseryId: string,
  classroomId: string,
): boolean {
  if (clean(input.publicationStatus) !== 'published') return false;
  if (clean(input.visibility) === 'private') return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  const audience = clean(input.audience);
  if (audience === 'parent' || audience === 'all' || audience === 'nursery') {
    return true;
  }
  if (audience !== 'classroom') return false;
  return (input.classroomIds ?? []).includes(classroomId.trim());
}

/** RSVP belongs to the signed-in parent and does not carry event content. */
export function keepParentEventRsvp(
  input: ParentEventRsvpInput,
  eventId: string,
  studentId: string,
  nurseryId: string,
  callerUid: string,
): boolean {
  if (clean(input.uid) !== callerUid.trim()) return false;
  if (clean(input.eventId) !== eventId.trim()) return false;
  if (clean(input.studentId) !== studentId.trim()) return false;
  if (clean(input.nurseryId) !== nurseryId.trim()) return false;
  return (
    input.status === 'going' ||
    input.status === 'not_going' ||
    input.status === 'maybe'
  );
}
