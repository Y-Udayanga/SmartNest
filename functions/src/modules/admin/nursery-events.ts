import { FieldPath, FieldValue, getFirestore, Timestamp, type Firestore, type Query, type Transaction } from 'firebase-admin/firestore';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';

type Fields = Record<string, unknown>;
type VerifiedRequest = Pick<CallableRequest<unknown>, 'auth' | 'data'>;
const timeZone = 'Asia/Colombo';
const localFormatter = new Intl.DateTimeFormat('en-GB', {
  timeZone, year: 'numeric', month: '2-digit', day: '2-digit',
  hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
});
const categories = new Set(['School Events', 'Parent Meetings', 'Holidays', 'Celebrations', 'Educational Programs']);

function invalid(message: string): never {
  throw new HttpsError('invalid-argument', message);
}

function object(value: unknown, allowed: string[]): Fields {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return invalid('Invalid event request.');
  const data = value as Fields;
  if (Object.keys(data).some((key) => !allowed.includes(key))) return invalid('Unexpected event request fields.');
  return data;
}

function validId(value: unknown): value is string {
  return typeof value === 'string' && value.length > 0 && value.length <= 128 &&
    value.trim() === value && !value.includes('/') && value !== '.' && value !== '..' &&
    !/^__.*__$/.test(value);
}

function id(value: unknown): string {
  if (!validId(value)) return invalid('Invalid event or classroom ID.');
  return value;
}

function text(value: unknown, label: string, max: number, required = false): string {
  if (value == null && !required) return '';
  if (typeof value !== 'string' || value.trim().length > max || (required && !value.trim())) {
    return invalid(`Invalid ${label}.`);
  }
  return value.trim();
}

export function eventLocalTime(value: Timestamp): string {
  const parts = Object.fromEntries(localFormatter.formatToParts(value.toDate())
    .filter((part) => part.type !== 'literal').map((part) => [part.type, part.value]));
  return `${parts.year}-${parts.month}-${parts.day}T${parts.hour}:${parts.minute}`;
}

export function eventTimestamp(value: unknown): Timestamp {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$/.test(value) ||
      Number(value.slice(0, 4)) < 2000) return invalid('Enter a valid date and time in Asia/Colombo.');
  const expected = Date.parse(value + ':00Z');
  if (!Number.isFinite(expected)) return invalid('Invalid event date.');
  let instant = expected;
  for (let attempt = 0; attempt < 3; attempt++) {
    const observed = Date.parse(eventLocalTime(Timestamp.fromMillis(instant)) + ':00Z');
    instant += expected - observed;
  }
  const timestamp = Timestamp.fromMillis(instant);
  if (eventLocalTime(timestamp) !== value) return invalid('Invalid event date.');
  return timestamp;
}

function principal(request: Pick<CallableRequest<unknown>, 'auth'>, role: 'admin' | 'parent') {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to view nursery events.');
  const { uid, token } = request.auth;
  if (token.role !== role || !validId(token.nurseryId)) {
    throw new HttpsError('permission-denied', `A nursery ${role} account is required.`);
  }
  return { uid, nurseryId: token.nurseryId };
}

function eventInput(value: unknown) {
  const data = object(value, ['title', 'description', 'category', 'location', 'timezone',
    'startsLocal', 'endsLocal', 'audience', 'classroomIds', 'status', 'rsvpEnabled', 'rsvpClosesLocal']);
  if (data.timezone !== timeZone) return invalid('Event time zone must be Asia/Colombo.');
  const startsAt = eventTimestamp(data.startsLocal);
  const endsAt = eventTimestamp(data.endsLocal);
  if (endsAt.toMillis() <= startsAt.toMillis()) return invalid('The event must end after it starts.');
  if (data.status !== 'draft' && data.status !== 'published') return invalid('Choose draft or published.');
  if (typeof data.category !== 'string' || !categories.has(data.category)) return invalid('Invalid event category.');
  if (data.audience !== 'nursery' && data.audience !== 'classrooms') return invalid('Invalid event audience.');
  if (!Array.isArray(data.classroomIds) || data.classroomIds.length > 30) {
    return invalid('Select up to 30 classrooms, or choose the whole nursery.');
  }
  const classroomIds = data.classroomIds.map(id);
  if (new Set(classroomIds).size !== classroomIds.length ||
      (data.audience === 'nursery' && classroomIds.length > 0) ||
      (data.audience === 'classrooms' && classroomIds.length === 0)) {
    return invalid('Classroom audiences need unique classroom IDs. Nursery events have no classroom filter.');
  }
  if (typeof data.rsvpEnabled !== 'boolean') return invalid('Invalid RSVP option.');
  if (!data.rsvpEnabled && data.rsvpClosesLocal != null) return invalid('Disable the RSVP deadline when RSVP is off.');
  const rsvpClosesAt = data.rsvpEnabled ? eventTimestamp(data.rsvpClosesLocal) : null;
  if (rsvpClosesAt && rsvpClosesAt.toMillis() > startsAt.toMillis()) {
    return invalid('RSVP must close on or before the event starts.');
  }
  return {
    title: text(data.title, 'event title', 160, true),
    description: text(data.description, 'description', 2000),
    category: data.category,
    location: text(data.location, 'venue', 200, true),
    timezone: timeZone,
    startsAt, endsAt, audience: data.audience, classroomIds,
    status: data.status, published: data.status === 'published',
    rsvpEnabled: data.rsvpEnabled, rsvpClosesAt,
  };
}

export async function handleAdminNurseryEvents(request: VerifiedRequest, db: Firestore, clock = Date.now) {
  const { uid, nurseryId } = principal(request, 'admin');
  const data = object(request.data, ['action', 'eventId', 'event']);
  const action = data.action;
  if (action !== 'create' && action !== 'update' && action !== 'archive') return invalid('Unknown event action.');
  if ((action === 'create' && data.eventId !== undefined) || (action === 'archive' && data.event !== undefined)) {
    return invalid('Unexpected event fields.');
  }
  const input = action === 'archive' ? undefined : eventInput(data.event);
  const ref = action === 'create' ? db.collection('events').doc() : db.collection('events').doc(id(data.eventId));
  await db.runTransaction(async (tx) => {
    const now = clock();
    const nursery = await tx.get(db.collection('nurseries').doc(nurseryId));
    if (!nursery.exists) throw new HttpsError('failed-precondition', 'Nursery record is missing.');
    const previous = action === 'create' ? undefined : (await tx.get(ref)).data();
    if (action !== 'create' && previous?.nurseryId !== nurseryId) {
      throw new HttpsError('not-found', 'Event was not found in this nursery.');
    }
    const audit = { updatedAt: FieldValue.serverTimestamp(), updatedBy: uid };
    if (action === 'archive') {
      if (previous?.status !== 'archived') {
        tx.update(ref, {
          ...audit, status: 'archived', published: false,
          archivedAt: FieldValue.serverTimestamp(), archivedBy: uid,
        });
      }
      return;
    }
    if (!input) return invalid('Missing event.');
    if (previous?.status === 'archived') {
      throw new HttpsError('failed-precondition', 'Archived events cannot be edited.');
    }
    const rescheduled = !(previous?.startsAt instanceof Timestamp) ||
      !input.startsAt.isEqual(previous.startsAt) ||
      !(previous?.endsAt instanceof Timestamp) || !input.endsAt.isEqual(previous.endsAt);
    const newlyPublished = input.published && previous?.published !== true;
    if ((rescheduled || newlyPublished) && input.startsAt.toMillis() <= now) {
      throw new HttpsError('failed-precondition', 'Schedule new or newly published events in the future.');
    }
    const rsvpChanged = input.rsvpEnabled && (!previous?.rsvpEnabled ||
      !(previous?.rsvpClosesAt instanceof Timestamp) ||
      !input.rsvpClosesAt!.isEqual(previous.rsvpClosesAt));
    if (rsvpChanged && input.rsvpClosesAt!.toMillis() <= now) {
      throw new HttpsError('failed-precondition', 'Choose a future RSVP deadline.');
    }
    if (input.classroomIds.length > 0) {
      const rooms = await tx.getAll(...input.classroomIds.map((room) => db.collection('classrooms').doc(room)));
      if (rooms.some((room) => room.get('nurseryId') !== nurseryId || room.get('status') !== 'active')) {
        throw new HttpsError('failed-precondition', 'Choose existing active classrooms at this nursery.');
      }
    }
    const stored = { ...input, ...audit, organizer: text(nursery.get('name'), 'nursery name', 160, true) };
    if (action === 'create') {
      tx.create(ref, { ...stored, nurseryId, createdAt: FieldValue.serverTimestamp(), createdBy: uid });
    } else {
      tx.update(ref, stored);
    }
  });
  return { eventId: ref.id };
}

async function parentClassrooms(tx: Transaction, db: Firestore, uid: string, nurseryId: string) {
  const students = await tx.get(db.collection('students').where('nurseryId', '==', nurseryId)
    .where('guardianUids', 'array-contains', uid).where('status', '==', 'active'));
  const ids = [...new Set(students.docs.map((student) => student.get('classroomId')).filter(validId))];
  const active: string[] = [];
  for (let start = 0; start < ids.length; start += 30) {
    const classrooms = await tx.getAll(...ids.slice(start, start + 30).map((room) => db.collection('classrooms').doc(room)));
    active.push(...classrooms.filter((room) => room.get('nurseryId') === nurseryId && room.get('status') === 'active')
      .map((room) => room.id));
  }
  return active;
}

function visible(event: FirebaseFirestore.DocumentData, nurseryId: string, classroomIds: string[]) {
  return event.nurseryId === nurseryId && event.published === true &&
    event.status !== 'archived' && event.status !== 'draft' &&
    (event.audience === 'nursery' ||
      (event.audience === 'classrooms' && Array.isArray(event.classroomIds) &&
        event.classroomIds.some((room: unknown) => typeof room === 'string' && classroomIds.includes(room))));
}

function canRsvp(event: FirebaseFirestore.DocumentData, now: number) {
  return event.rsvpEnabled === true && event.startsAt instanceof Timestamp &&
    event.rsvpClosesAt instanceof Timestamp &&
    now < event.startsAt.toMillis() && now < event.rsvpClosesAt.toMillis();
}

/** Call from the parent's trusted RSVP transaction using its verified callable auth. */
export async function loadEventRsvpEligibility(
  tx: Transaction, db: Firestore, request: Pick<CallableRequest<unknown>, 'auth'>, eventId: string, now = Date.now(),
) {
  const { uid, nurseryId } = principal(request, 'parent');
  const event = (await tx.get(db.collection('events').doc(id(eventId)))).data();
  const rooms = event?.audience === 'classrooms' ? await parentClassrooms(tx, db, uid, nurseryId) : [];
  if (!event || !visible(event, nurseryId, rooms) || !canRsvp(event, now)) {
    throw new HttpsError('permission-denied', 'This event is not accepting your RSVP.');
  }
  return { uid, nurseryId, eventId };
}

export async function handleParentNurseryEvents(request: VerifiedRequest, db: Firestore, clock = Date.now) {
  const { uid, nurseryId } = principal(request, 'parent');
  const data = object(request.data, ['timezone', 'fromLocal', 'untilLocal', 'pageSize', 'cursor']);
  if (data.timezone !== timeZone) return invalid('Calendar time zone must be Asia/Colombo.');
  const from = eventTimestamp(data.fromLocal);
  const until = eventTimestamp(data.untilLocal);
  if (until.toMillis() <= from.toMillis() || until.toMillis() - from.toMillis() > 93 * 86400000) {
    return invalid('Choose a calendar range of up to 93 days.');
  }
  const pageSize = data.pageSize ?? 30;
  if (typeof pageSize !== 'number' || !Number.isInteger(pageSize) || pageSize < 1 || pageSize > 50) {
    return invalid('Page size must be between one and 50.');
  }
  let cursor: { startsAt: Timestamp; id: string } | undefined;
  if (data.cursor != null) {
    const value = object(data.cursor, ['startsAt', 'id']);
    if (typeof value.startsAt !== 'string') return invalid('Invalid calendar cursor.');
    const parsed = new Date(value.startsAt);
    if (!Number.isFinite(parsed.valueOf())) return invalid('Invalid calendar cursor.');
    cursor = { startsAt: Timestamp.fromDate(parsed), id: id(value.id) };
  }
  return db.runTransaction(async (tx) => {
    const now = clock();
    const roomIds = await parentClassrooms(tx, db, uid, nurseryId);
    const base: Query = db.collection('events').where('nurseryId', '==', nurseryId)
      .where('published', '==', true).where('startsAt', '>=', from).where('startsAt', '<', until)
      .orderBy('startsAt').orderBy(FieldPath.documentId());
    const queries = [base.where('audience', '==', 'nursery')];
    for (let start = 0; start < roomIds.length; start += 30) {
      queries.push(base.where('audience', '==', 'classrooms')
        .where('classroomIds', 'array-contains-any', roomIds.slice(start, start + 30)));
    }
    const events = new Map<string, FirebaseFirestore.QueryDocumentSnapshot>();
    for (const query of queries) {
      const scoped = cursor ? query.startAfter(cursor.startsAt, cursor.id) : query;
      const snapshot = await tx.get(scoped.limit(pageSize + 1));
      for (const doc of snapshot.docs) {
        if (visible(doc.data(), nurseryId, roomIds)) events.set(doc.id, doc);
      }
    }
    const ordered = [...events.values()].sort((a, b) =>
      a.get('startsAt').toMillis() - b.get('startsAt').toMillis() ||
      (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
    const page = ordered.slice(0, pageSize);
    const last = page.at(-1);
    return {
      events: page.map((doc) => {
        const event = doc.data();
        return {
          id: doc.id, nurseryId, title: event.title, description: event.description,
          category: event.category, location: event.location, organizer: event.organizer,
          timezone: timeZone,
          startsAt: event.startsAt.toDate().toISOString(),
          endsAt: event.endsAt instanceof Timestamp ? event.endsAt.toDate().toISOString() : null,
          startsLocal: eventLocalTime(event.startsAt),
          endsLocal: event.endsAt instanceof Timestamp ? eventLocalTime(event.endsAt) : null,
          rsvpEnabled: event.rsvpEnabled === true,
          rsvpClosesAt: event.rsvpClosesAt instanceof Timestamp ? event.rsvpClosesAt.toDate().toISOString() : null,
          canRsvp: canRsvp(event, now),
        };
      }),
      nextCursor: ordered.length > pageSize && last
        ? { startsAt: last.get('startsAt').toDate().toISOString(), id: last.id } : null,
    };
  }, { readOnly: true });
}

export const adminNurseryEvents = onCall((request) => handleAdminNurseryEvents(request, getFirestore()));
export const parentNurseryEvents = onCall((request) => handleParentNurseryEvents(request, getFirestore()));
