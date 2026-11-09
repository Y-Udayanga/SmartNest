import { getAuth, type Auth } from 'firebase-admin/auth';
import { FieldValue, getFirestore, Timestamp, type Firestore } from 'firebase-admin/firestore';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';

type Fields = Record<string, unknown>;
type Status = 'active' | 'pending' | 'inactive';
type Enrollment = {
  classroomId: string;
  guardianUids: string[];
  status: Status;
  profile: Fields & { studentDisplayId: string };
};

function invalid(message: string): never {
  throw new HttpsError('invalid-argument', message);
}

function record(value: unknown): Fields {
  if (!value || typeof value !== 'object' || Array.isArray(value)) {
    return invalid('Invalid student request.');
  }
  return value as Fields;
}

function text(value: unknown, label: string, max: number, required = false): string {
  if (value == null && !required) return '';
  if (typeof value !== 'string') return invalid(`Invalid ${label}.`);
  const trimmed = value.trim();
  if (trimmed.length > max || (required && !trimmed)) return invalid(`Invalid ${label}.`);
  return trimmed;
}

function validId(value: unknown): value is string {
  return typeof value === 'string' && value.length > 0 && value.length <= 128 &&
    value.trim() === value && !value.includes('/') && value !== '.' && value !== '..' &&
    !/^__.*__$/.test(value);
}

function id(value: unknown, label: string): string {
  if (!validId(value)) return invalid(`Invalid ${label}.`);
  return value;
}

function date(value: unknown, label: string): Date {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    return invalid(`Invalid ${label}.`);
  }
  const parsed = new Date(`${value}T00:00:00Z`);
  if (!Number.isFinite(parsed.valueOf()) || parsed.toISOString().slice(0, 10) !== value ||
      parsed.getUTCFullYear() < 1900) {
    return invalid(`Invalid ${label}.`);
  }
  return parsed;
}

function status(value: unknown): Status {
  if (value === 'active' || value === 'pending' || value === 'inactive') return value;
  return invalid('Invalid enrollment status.');
}

const optionalProfileFields = {
  gender: 30, parentName: 160, relationship: 60, parentPhone: 40, parentEmail: 254,
  emergencyContact: 60, secondaryEmergencyContact: 60, bloodGroup: 10, avatarEmoji: 32,
  emergencyNotes: 1000, notes: 2000,
} as const;

function referenceKey(value: string): string {
  return value.trim().toUpperCase();
}

function enrollment(value: unknown): Enrollment {
  const data = record(value);
  const profile = record(data.profile);
  const studentDisplayId = text(profile.studentDisplayId, 'enrollment reference', 64, true);
  const birth = date(profile.dateOfBirth, 'birth date');
  const enrolled = date(profile.enrollmentDate, 'enrollment date');
  const todayInColombo = new Date(Date.now() + 330 * 60_000);
  if (birth > todayInColombo || birth > enrolled) {
    return invalid('Birth date must be on or before the enrollment date and today.');
  }
  if (!Array.isArray(data.guardianUids) || data.guardianUids.length < 1 ||
      data.guardianUids.length > 10) {
    return invalid('Provide between one and ten guardian account UIDs.');
  }
  const guardianUids = data.guardianUids.map((uid) => id(uid, 'guardian account UID'));
  if (new Set(guardianUids).size !== guardianUids.length) {
    return invalid('Each guardian account UID must be unique.');
  }
  const allergies = profile.allergiesDietary ?? [];
  if (!Array.isArray(allergies) || allergies.length > 25) {
    return invalid('Provide at most 25 allergies or dietary notes.');
  }
  return {
    classroomId: data.classroomId === '' ? '' : id(data.classroomId, 'classroom ID'),
    guardianUids,
    status: status(data.status),
    profile: {
      studentDisplayId,
      fullName: text(profile.fullName, 'student name', 160, true),
      dateOfBirth: Timestamp.fromDate(birth),
      enrollmentDate: Timestamp.fromDate(enrolled),
      allergiesDietary: allergies.map((item) => text(item, 'allergy or dietary note', 120, true)),
      ...Object.fromEntries(Object.entries(optionalProfileFields)
        .map(([key, max]) => [key, text(profile[key], key, max)])),
    },
  };
}

export async function handleAdminStudentEnrollment(
  request: Pick<CallableRequest<unknown>, 'auth' | 'data'>,
  db: Firestore,
  auth: Auth,
): Promise<{ studentId: string }> {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to manage enrollment.');
  const { uid, token } = request.auth;
  const nurseryId = token.nurseryId;
  if (token.role !== 'admin' || !validId(nurseryId)) {
    throw new HttpsError('permission-denied', 'Only nursery administrators can manage enrollment.');
  }

  const data = record(request.data);
  const action = data.action;
  if (action !== 'create' && action !== 'update' && action !== 'archive' &&
      action !== 'setStatus' && action !== 'setClassroom') {
    return invalid('Unknown enrollment action.');
  }
  const allowed = {
    create: ['action', 'student'],
    update: ['action', 'studentId', 'student'],
    archive: ['action', 'studentId'],
    setStatus: ['action', 'studentId', 'status'],
    setClassroom: ['action', 'studentId', 'classroomId'],
  }[action];
  if (Object.keys(data).some((key) => !allowed.includes(key))) {
    return invalid('Unexpected student request fields.');
  }

  const input = action === 'create' || action === 'update' ? enrollment(data.student) : undefined;
  const students = db.collection('students');
  const student = action === 'create' ? students.doc() : students.doc(id(data.studentId, 'student ID'));
  const nursery = db.collection('nurseries').doc(nurseryId);
  const requestedStatus = action === 'setStatus' ? status(data.status) : undefined;
  const requestedRoom = action === 'setClassroom'
    ? (data.classroomId === '' ? '' : id(data.classroomId, 'classroom ID')) : undefined;

  if (input) {
    // UID existence alone is insufficient. Only enabled parent accounts with
    // the same trusted nursery claim can be linked.
    const accounts = await auth.getUsers(input.guardianUids.map((guardianUid) => ({ uid: guardianUid })));
    if (accounts.users.length !== input.guardianUids.length || accounts.users.some((user) =>
      user.disabled || user.customClaims?.role !== 'parent' || user.customClaims?.nurseryId !== nurseryId)) {
      return invalid('Every guardian UID must belong to an enabled parent account at this nursery.');
    }
  }

  await db.runTransaction(async (tx) => {
    // Every enrollment mutation writes the same nursery document. This makes
    // competing transactions retry even if their capacity/reference query was empty.
    const nurseryRecord = await tx.get(nursery);
    if (!nurseryRecord.exists) throw new HttpsError('failed-precondition', 'Nursery record is missing.');
    const current = action === 'create' ? undefined : (await tx.get(student)).data();
    if (action !== 'create' && (!current || current.nurseryId !== nurseryId)) {
      throw new HttpsError('not-found', 'Student record was not found in this nursery.');
    }
    if (current?.status === 'archived') {
      if (action === 'archive') return;
      throw new HttpsError('failed-precondition', 'Archived student records cannot be edited.');
    }

    const audit = { updatedAt: FieldValue.serverTimestamp(), updatedBy: uid };
    if (action === 'archive') {
      tx.update(student, {
        ...audit, status: 'archived', archivedAt: FieldValue.serverTimestamp(), archivedBy: uid,
      });
    } else {
      const classroomId = input?.classroomId ?? requestedRoom ?? current?.classroomId ?? '';
      const nextStatus = input?.status ?? requestedStatus ?? status(current?.status);
      const classroomChanged = action === 'create' || classroomId !== (current?.classroomId ?? '');
      const takingSeat = nextStatus === 'active' && (classroomChanged || current?.status !== 'active');

      if (!classroomId && takingSeat && action !== 'setClassroom') {
        throw new HttpsError('failed-precondition', 'Select an active classroom before activating enrollment.');
      }
      if (classroomId && (input || classroomChanged || takingSeat)) {
        const room = (await tx.get(db.collection('classrooms').doc(id(classroomId, 'classroom ID')))).data();
        if (!room || room.nurseryId !== nurseryId) {
          throw new HttpsError('failed-precondition', 'Select a classroom at this nursery.');
        }
        if ((classroomChanged || takingSeat) && (room.status !== 'active' ||
            !Number.isSafeInteger(room.capacity) || room.capacity <= 0)) {
          throw new HttpsError('failed-precondition', 'Select an active classroom at this nursery.');
        }
        if (takingSeat) {
          const occupants = await tx.get(students.where('nurseryId', '==', nurseryId)
            .where('classroomId', '==', classroomId).where('status', '==', 'active')
            .limit(room.capacity));
          if (occupants.size >= room.capacity) {
            throw new HttpsError('failed-precondition', 'The selected classroom is full.');
          }
        }
      }

      if (input && (action === 'create' ||
          input.profile.studentDisplayId !== current?.profile?.studentDisplayId)) {
        // Include archived records and legacy references with mixed casing.
        const reference = referenceKey(input.profile.studentDisplayId);
        const references = await tx.get(students.where('nurseryId', '==', nurseryId)
          .select('profile.studentDisplayId'));
        if (references.docs.some((doc) => {
          const storedReference = doc.get('profile.studentDisplayId');
          const existing = typeof storedReference === 'string' ? storedReference : doc.id;
          return doc.id !== student.id && referenceKey(existing) === reference;
        })) {
          throw new HttpsError('already-exists', 'This enrollment reference is already in use.');
        }
      }

      const changes = { ...audit, classroomId, status: nextStatus };
      if (action === 'create' && input) {
        tx.create(student, {
          ...changes, nurseryId, guardianUids: input.guardianUids, profile: input.profile,
          createdAt: FieldValue.serverTimestamp(), createdBy: uid,
        });
      } else if (input) {
        tx.update(student, {
          ...changes, guardianUids: input.guardianUids,
          profile: { ...current?.profile, ...input.profile },
        });
      } else {
        tx.update(student, changes);
      }
    }

    tx.update(nursery, { studentEnrollmentRevision: FieldValue.increment(1) });
  });
  return { studentId: student.id };
}

// The shared Functions entrypoint initializes the Admin SDK and exports this callable.
export const adminStudentEnrollment = onCall((request) =>
  handleAdminStudentEnrollment(request, getFirestore(), getAuth()));
