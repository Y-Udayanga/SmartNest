import { getAuth, type Auth } from 'firebase-admin/auth';
import { FieldValue, getFirestore, type Firestore } from 'firebase-admin/firestore';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';
import { activeClassroomStudents } from './classroom-occupancy.js';
import { loadClassroomTeacher } from './staff-employment.js';

type Fields = Record<string, unknown>;

function invalid(message: string): never {
  throw new HttpsError('invalid-argument', message);
}

function record(value: unknown): Fields {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return invalid('Invalid classroom request.');
  return value as Fields;
}

function only(data: Fields, fields: string[]) {
  if (Object.keys(data).some((key) => !fields.includes(key))) invalid('Unexpected classroom request fields.');
}

function validId(value: unknown): value is string {
  return typeof value === 'string' && value.length > 0 && value.length <= 128 &&
    value.trim() === value && !value.includes('/') && value !== '.' && value !== '..' &&
    !/^__.*__$/.test(value);
}

function id(value: unknown): string {
  if (!validId(value)) return invalid('Invalid classroom or staff ID.');
  return value;
}

function text(value: unknown, label: string, max: number, required = false): string {
  if (value == null && !required) return '';
  if (typeof value !== 'string' || value.trim().length > max || (required && !value.trim())) {
    return invalid(`Invalid ${label}.`);
  }
  return value.trim();
}

function capacity(value: unknown): number {
  if (typeof value !== 'number' || !Number.isInteger(value) || value < 1 || value >= 2147483647) {
    return invalid('Enter a positive classroom capacity.');
  }
  return value;
}

function status(value: unknown) {
  if (value === 'active' || value === 'maintenance' || value === 'archived') return value;
  return invalid('Invalid classroom status.');
}

function profile(value: unknown) {
  const data = record(value);
  only(data, ['name', 'roomNumber', 'ageGroup', 'capacity', 'status', 'emoji', 'schedule', 'description']);
  return {
    name: text(data.name, 'classroom name', 120, true),
    roomNumber: text(data.roomNumber, 'room number', 50, true),
    ageGroup: text(data.ageGroup, 'age group', 100, true),
    capacity: capacity(data.capacity),
    status: status(data.status),
    emoji: text(data.emoji, 'classroom icon', 32),
    schedule: text(data.schedule, 'schedule', 300),
    description: text(data.description, 'classroom description', 2000),
  };
}

const positions = [
  ['leadStaffId', 'leadTeacherUid'],
  ['assistantStaffId', 'assistantTeacherUid'],
] as const;

function roomKey(value: unknown) {
  return typeof value === 'string' ? value.trim().toLowerCase() : '';
}

export async function handleAdminClassroomManagement(
  request: Pick<CallableRequest<unknown>, 'auth' | 'data'>, db: Firestore, auth: Auth,
) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to manage classrooms.');
  const { uid, token } = request.auth;
  const nurseryId = token.nurseryId;
  if (token.role !== 'admin' || !validId(nurseryId)) {
    throw new HttpsError('permission-denied', 'Only nursery administrators can manage classrooms.');
  }
  const data = record(request.data);
  const action = data.action;
  if (action !== 'create' && action !== 'update' && action !== 'setStatus') {
    return invalid('Unknown classroom action.');
  }

  const creating = action === 'create';
  const editing = action !== 'setStatus';
  only(data, [
    'action', ...(!creating ? ['classroomId'] : []),
    ...(editing ? ['classroom', ...positions.map(([key]) => key)] : ['status']),
  ]);
  const input = editing ? profile(data.classroom) : undefined;
  const nextStatus = input?.status ?? status(data.status);
  const positionChanges = positions.flatMap(([key, field]) => {
    if (!Object.hasOwn(data, key)) return [];
    const staffId = data[key];
    return [{ field, staffId: staffId === null ? null : id(staffId) }];
  });

  const classrooms = db.collection('classrooms');
  const room = creating ? classrooms.doc() : classrooms.doc(id(data.classroomId));
  const nursery = db.collection('nurseries').doc(nurseryId);
  await db.runTransaction(async (tx) => {
    // Enrollment writes use the same nursery document and revision. This
    // serializes checks even when the occupancy query returns no students.
    if (!(await tx.get(nursery)).exists) {
      throw new HttpsError('failed-precondition', 'Nursery record is missing.');
    }
    const previous = creating ? undefined : (await tx.get(room)).data();
    if (!creating && previous?.nurseryId !== nurseryId) {
      throw new HttpsError('not-found', 'Classroom was not found in this nursery.');
    }
    if (!creating) {
      const newCapacity = input?.capacity ?? capacity(previous?.capacity);
      const active = await tx.get(activeClassroomStudents(db, nurseryId, room.id)
        .limit(nextStatus === 'archived' ? 1 : newCapacity + 1));
      if (nextStatus === 'archived' && !active.empty) {
        throw new HttpsError('failed-precondition', 'Transfer active students before archiving this classroom.');
      }
      if (active.size > newCapacity) {
        throw new HttpsError('failed-precondition', 'Capacity cannot be lower than current active enrollment.');
      }
    }

    if (input && (input.name !== previous?.name || input.roomNumber !== previous?.roomNumber)) {
      const existing = await tx.get(classrooms.where('nurseryId', '==', nurseryId).select('name', 'roomNumber'));
      if (existing.docs.some((doc) => doc.id !== room.id &&
        (roomKey(doc.get('name')) === roomKey(input.name) ||
          roomKey(doc.get('roomNumber')) === roomKey(input.roomNumber)))) {
        throw new HttpsError('already-exists', 'A classroom with this name or room number already exists.');
      }
    }

    const audit = { updatedAt: FieldValue.serverTimestamp(), updatedBy: uid };
    const roomFields: FirebaseFirestore.UpdateData<FirebaseFirestore.DocumentData> = {
      ...input, ...audit, status: nextStatus,
    };
    if (nextStatus === 'archived') {
      if (positionChanges.some((entry) => entry.staffId)) {
        return invalid('Archive the classroom without selecting new teachers.');
      }
      const members = await tx.get(db.collection('staff').where('nurseryId', '==', nurseryId)
        .where('assignedClassroomIds', 'array-contains', room.id).limit(450));
      if (members.size === 450) {
        throw new HttpsError('failed-precondition', 'Remove classroom staff assignments before archiving.');
      }
      for (const member of members.docs) {
        tx.update(member.ref, { ...audit, assignedClassroomIds: FieldValue.arrayRemove(room.id) });
      }
      roomFields.staffUids = [];
      if (!creating) {
        roomFields.leadTeacherUid = FieldValue.delete();
        roomFields.assistantTeacherUid = FieldValue.delete();
      }
      if (previous?.status !== 'archived') {
        roomFields.archivedAt = FieldValue.serverTimestamp();
        roomFields.archivedBy = uid;
      }
    } else {
      if (nextStatus !== 'active' && positionChanges.some((entry) => entry.staffId)) {
        throw new HttpsError('failed-precondition', 'Activate the classroom before assigning teachers.');
      }
      const teachers = [];
      const assigned = new Map(positions.map(([, field]) => [field, previous?.[field] ?? null]));
      for (const { field, staffId } of positionChanges) {
        const teacher = staffId ? await loadClassroomTeacher(tx, db, auth, nurseryId, room.id, staffId) : null;
        assigned.set(field, teacher?.uid ?? null);
        if (teacher) {
          teachers.push(teacher);
          roomFields[field] = teacher.uid;
        } else if (!creating) {
          roomFields[field] = FieldValue.delete();
        }
      }
      const lead = assigned.get('leadTeacherUid');
      if (positionChanges.length > 0 && lead && lead === assigned.get('assistantTeacherUid')) {
        return invalid('Choose different staff members for lead and assistant.');
      }
      if (creating) {
        roomFields.staffUids = teachers.map((teacher) => teacher.uid);
      } else if (teachers.length > 0) {
        roomFields.staffUids = FieldValue.arrayUnion(...teachers.map((teacher) => teacher.uid));
      }
      for (const teacher of teachers) {
        tx.update(teacher.ref, { ...audit, assignedClassroomIds: teacher.rooms });
      }
    }

    if (creating) {
      tx.create(room, { ...roomFields, nurseryId, createdAt: FieldValue.serverTimestamp(), createdBy: uid });
    } else {
      tx.update(room, roomFields);
    }
    tx.update(nursery, { studentEnrollmentRevision: FieldValue.increment(1) });
  });

  return { classroomId: room.id };
}

export const adminClassroomManagement = onCall((request) =>
  handleAdminClassroomManagement(request, getFirestore(), getAuth()));
