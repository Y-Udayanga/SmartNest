import { getAuth, type Auth, type UserRecord } from 'firebase-admin/auth';
import { FieldValue, getFirestore, Timestamp, type Firestore, type Transaction } from 'firebase-admin/firestore';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';

const jobTitles = {
  leadTeacher: 'Lead Teacher',
  nurseryTeacher: 'Nursery Teacher',
  assistantTeacher: 'Assistant Teacher',
  classroomAssistant: 'Classroom Assistant',
  nurseryCoordinator: 'Nursery Coordinator',
  supportStaff: 'Support Staff',
  earlyYearsEducator: 'Early Years Educator',
  nurseryNurse: 'Nursery Nurse',
  administrator: 'Administrator',
  specialNeedsAide: 'Special Needs Aide',
} as const;
const teachingJobs = new Set([
  'leadTeacher', 'nurseryTeacher', 'assistantTeacher', 'classroomAssistant', 'earlyYearsEducator',
]);
type Fields = Record<string, unknown>;
type EmploymentStatus = 'active' | 'onLeave' | 'inactive';

function invalid(message: string): never {
  throw new HttpsError('invalid-argument', message);
}

function object(value: unknown): Fields {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return invalid('Invalid staff request.');
  return value as Fields;
}

function only(data: Fields, keys: string[]) {
  if (Object.keys(data).some((key) => !keys.includes(key))) invalid('Unexpected staff request fields.');
}

function validId(value: unknown): value is string {
  return typeof value === 'string' && value.length > 0 && value.length <= 128 &&
    value.trim() === value && !value.includes('/') && value !== '.' && value !== '..' &&
    !/^__.*__$/.test(value);
}

function id(value: unknown): string {
  if (!validId(value)) return invalid('Invalid staff, classroom, or account ID.');
  return value;
}

function text(value: unknown, label: string, limit: number, required = false): string {
  if (value == null && !required) return '';
  if (typeof value !== 'string' || value.trim().length > limit || (required && !value.trim())) {
    return invalid(`Invalid ${label}.`);
  }
  return value.trim();
}

function status(value: unknown): EmploymentStatus {
  if (value === 'active' || value === 'onLeave' || value === 'inactive') return value;
  return invalid('Invalid staff employment status.');
}

function classrooms(value: unknown): string[] {
  if (!Array.isArray(value) || value.length > 30) return invalid('Select at most 30 classrooms.');
  const ids = value.map(id);
  if (new Set(ids).size !== ids.length) return invalid('Classroom assignments must be unique.');
  return ids;
}

function profile(value: unknown) {
  const data = object(value);
  only(data, ['fullName', 'honorific', 'jobRole', 'email', 'phone', 'joiningDate',
    'avatarEmoji', 'yearsOfExperience', 'qualifications', 'bio', 'notes']);
  const jobRole = data.jobRole;
  if (typeof jobRole !== 'string' || !Object.hasOwn(jobTitles, jobRole)) {
    return invalid('Invalid employment job.');
  }
  const email = text(data.email, 'staff email', 254, true).toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) return invalid('Enter a valid staff email.');
  const date = data.joiningDate;
  if (typeof date !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(date)) return invalid('Invalid joining date.');
  const joining = new Date(`${date}T00:00:00Z`);
  if (!Number.isFinite(joining.valueOf()) || joining.toISOString().slice(0, 10) !== date ||
      joining.getUTCFullYear() < 1900) return invalid('Invalid joining date.');
  const years = data.yearsOfExperience;
  if (typeof years !== 'number' || !Number.isInteger(years) || years < 0 || years > 80) {
    return invalid('Enter a valid number of years of experience.');
  }
  const qualifications = data.qualifications ?? [];
  if (!Array.isArray(qualifications) || qualifications.length > 25) return invalid('Too many qualifications.');
  return {
    fullName: text(data.fullName, 'staff name', 160, true),
    honorific: text(data.honorific, 'honorific', 40),
    jobRole,
    jobTitle: jobTitles[jobRole as keyof typeof jobTitles],
    email,
    phone: text(data.phone, 'staff phone', 40),
    joiningDate: Timestamp.fromDate(joining),
    avatarEmoji: text(data.avatarEmoji, 'staff avatar', 40),
    yearsOfExperience: years,
    qualifications: qualifications.map((item) => text(item, 'qualification', 120, true)),
    bio: text(data.bio, 'staff bio', 2000),
    notes: text(data.notes, 'staff notes', 2000),
  };
}

type StaffChange =
  | { action: 'create' | 'update'; staffId?: string; profile: ReturnType<typeof profile>;
      authUid?: string; status: EmploymentStatus; rooms: string[]; requestProvisioning: boolean }
  | { action: 'assign'; staffId: string; rooms: string[] }
  | { action: 'setStatus'; staffId: string; status: EmploymentStatus }
  | { action: 'completeProvisioning'; staffId: string; authUid: string };

async function verifiedStaff(auth: Auth, uid: string, nurseryId: string): Promise<UserRecord> {
  let account: UserRecord;
  try {
    account = await auth.getUser(uid);
  } catch (error) {
    if ((error as { code?: string }).code !== 'auth/user-not-found') throw error;
    return invalid('Select an existing staff account at this nursery.');
  }
  const claims = account.customClaims;
  if (account.disabled || claims?.nurseryId !== nurseryId ||
      (claims.role !== 'teacher' && claims.role !== 'admin')) {
    return invalid('Select an enabled teacher or administrator account at this nursery.');
  }
  return account;
}

function requireTeacher(account: UserRecord | undefined, job: string, employment: string) {
  if (employment !== 'active' || !teachingJobs.has(job) || account?.customClaims?.role !== 'teacher') {
    throw new HttpsError('failed-precondition', 'Classroom assignments require an active staff member with a linked teacher account.');
  }
}

async function reserveLink(
  tx: Transaction, db: Firestore, uid: string, staffId: string, nurseryId: string,
) {
  const link = db.collection('staffAuthLinks').doc(uid);
  const reservation = await tx.get(link);
  const existing = await tx.get(db.collection('staff').where('authUid', '==', uid).limit(2));
  if ((reservation.exists && reservation.get('staffId') !== staffId) ||
      existing.docs.some((doc) => doc.id !== staffId)) {
    throw new HttpsError('already-exists', 'This account is already linked to a staff record.');
  }
  return { link, fields: { staffId, nurseryId, createdAt: FieldValue.serverTimestamp() } };
}

async function changeStaff(
  db: Firestore, auth: Auth, nurseryId: string, actorUid: string, change: StaffChange,
) {
  const staff = db.collection('staff');
  const ref = change.action === 'create' ? staff.doc() : staff.doc(change.staffId!);
  await db.runTransaction(async (tx) => {
    const previous = change.action === 'create' ? undefined : (await tx.get(ref)).data();
    if (change.action !== 'create' && previous?.nurseryId !== nurseryId) {
      throw new HttpsError('not-found', 'Staff record was not found in this nursery.');
    }
    const edit = change.action === 'create' || change.action === 'update' ? change : undefined;
    const oldUid = previous?.authUid || null;
    const linkedUid = ('authUid' in change ? change.authUid : undefined) ?? oldUid;
    const newLink = linkedUid != null && linkedUid !== oldUid;
    if (oldUid && newLink) {
      throw new HttpsError('failed-precondition', 'An existing staff account link cannot be replaced here.');
    }

    const employment = 'status' in change ? change.status : previous!.status;
    const oldRooms: string[] = previous?.assignedClassroomIds ?? [];
    const desiredRooms = 'rooms' in change ? change.rooms : oldRooms;
    if (employment !== 'active' && desiredRooms.some((room) =>
      change.action === 'assign' || !oldRooms.includes(room))) {
      requireTeacher(undefined, '', employment);
    }
    const rooms = employment === 'active' ? desiredRooms : [];
    const account = linkedUid && (newLink || rooms.length > 0)
      ? await verifiedStaff(auth, linkedUid, nurseryId) : undefined;
    if (rooms.length > 0) requireTeacher(account, edit?.profile.jobRole ?? previous?.jobRole, employment);

    const audit = { updatedAt: FieldValue.serverTimestamp(), updatedBy: actorUid };
    let provisioning = previous?.provisioning ?? null;
    if (change.action === 'completeProvisioning') {
      if (oldUid === change.authUid && provisioning?.status === 'linked') return;
      if (employment === 'inactive' || provisioning?.status !== 'requested' ||
          account?.email?.toLowerCase() !== provisioning.email) {
        throw new HttpsError('failed-precondition', 'There is no matching pending provisioning request.');
      }
    }
    if (edit?.requestProvisioning) {
      if (linkedUid || employment === 'inactive') {
        throw new HttpsError('failed-precondition', 'Provisioning requires an unlinked staff record in employment.');
      }
      if (provisioning?.status !== 'requested' || provisioning.email !== edit.profile.email) {
        provisioning = {
          status: 'requested', email: edit.profile.email,
          requestedAt: FieldValue.serverTimestamp(), requestedBy: actorUid,
        };
      }
    } else if (provisioning?.status === 'requested' &&
        (employment === 'inactive' || (edit && edit.profile.email !== provisioning.email))) {
      provisioning = { ...provisioning, status: 'cancelled', cancelledAt: FieldValue.serverTimestamp() };
    }
    if (newLink && provisioning?.status === 'requested') {
      if (account?.email?.toLowerCase() !== provisioning.email) {
        throw new HttpsError('failed-precondition', 'The account email does not match the pending request.');
      }
      provisioning = { ...provisioning, status: 'linked', linkedAt: FieldValue.serverTimestamp() };
    }

    const reservation = newLink ? await reserveLink(tx, db, linkedUid, ref.id, nurseryId) : undefined;
    const roomCollection = db.collection('classrooms');
    const roomRefs = [...new Set([...oldRooms, ...rooms])]
      .map((roomId) => roomCollection.doc(id(roomId)));
    const roomDocs = roomRefs.length > 0 ? await tx.getAll(...roomRefs) : [];
    if (linkedUid && employment !== 'active') {
      // Legacy rosters may contain the UID even when the staff record omitted
      // the reverse link. Deactivation must clear those access links too.
      const legacyRooms = await tx.get(roomCollection.where('nurseryId', '==', nurseryId)
        .where('staffUids', 'array-contains', linkedUid));
      const known = new Set(roomDocs.map((room) => room.id));
      roomDocs.push(...legacyRooms.docs.filter((room) => !known.has(room.id)));
    }
    for (const room of roomDocs) {
      if (rooms.includes(room.id) && (room.get('nurseryId') !== nurseryId || room.get('status') !== 'active')) {
        throw new HttpsError('failed-precondition', 'Select active classrooms at this nursery.');
      }
    }

    if (reservation) tx.set(reservation.link, reservation.fields);
    for (const room of roomDocs) {
      if (room.get('nurseryId') !== nurseryId || !linkedUid) continue;
      if (rooms.includes(room.id)) {
        tx.update(room.ref, { ...audit, staffUids: FieldValue.arrayUnion(linkedUid) });
      } else {
        tx.update(room.ref, {
          ...audit, staffUids: FieldValue.arrayRemove(linkedUid),
          ...(room.get('leadTeacherUid') === linkedUid ? { leadTeacherUid: FieldValue.delete() } : {}),
          ...(room.get('assistantTeacherUid') === linkedUid ? { assistantTeacherUid: FieldValue.delete() } : {}),
        });
      }
    }
    const fields = {
      ...edit?.profile, ...audit, authUid: linkedUid, status: employment,
      assignedClassroomIds: rooms, provisioning,
      ...(employment === 'inactive' && previous?.status !== 'inactive'
        ? { deactivatedAt: FieldValue.serverTimestamp(), deactivatedBy: actorUid } : {}),
    };
    if (change.action === 'create') {
      tx.create(ref, { ...fields, nurseryId, createdAt: FieldValue.serverTimestamp(), createdBy: actorUid });
    } else {
      tx.update(ref, fields);
    }
  });
  return { staffId: ref.id };
}

export async function loadClassroomTeacher(
  tx: Transaction, db: Firestore, auth: Auth, nurseryId: string, roomId: string, staffId: string,
) {
  const ref = db.collection('staff').doc(staffId);
  const member = (await tx.get(ref)).data();
  if (member?.nurseryId !== nurseryId) {
    throw new HttpsError('not-found', 'Staff record was not found in this nursery.');
  }
  const account = member.authUid ? await verifiedStaff(auth, member.authUid, nurseryId) : undefined;
  requireTeacher(account, member.jobRole, member.status);
  const rooms: string[] = member.assignedClassroomIds ?? [];
  if (!rooms.includes(roomId) && rooms.length >= 30) return invalid('Select at most 30 classrooms.');
  return { ref, uid: account!.uid, rooms: [...new Set([...rooms, roomId])] };
}

async function setLead(
  db: Firestore, auth: Auth, nurseryId: string, actorUid: string, roomId: string, staffId: string | null,
) {
  const room = db.collection('classrooms').doc(roomId);
  await db.runTransaction(async (tx) => {
    const target = (await tx.get(room)).data();
    if (target?.nurseryId !== nurseryId || target.status !== 'active') {
      throw new HttpsError('not-found', 'Active classroom was not found in this nursery.');
    }
    const audit = { updatedAt: FieldValue.serverTimestamp(), updatedBy: actorUid };
    if (!staffId) {
      tx.update(room, { ...audit, leadTeacherUid: FieldValue.delete() });
      return;
    }
    const teacher = await loadClassroomTeacher(tx, db, auth, nurseryId, roomId, staffId);
    if (teacher.uid === target.assistantTeacherUid) {
      return invalid('Choose different staff members for lead and assistant.');
    }
    tx.update(teacher.ref, { ...audit, assignedClassroomIds: teacher.rooms });
    tx.update(room, { ...audit, leadTeacherUid: teacher.uid, staffUids: FieldValue.arrayUnion(teacher.uid) });
  });
  return { staffId: staffId ?? '' };
}

export async function handleAdminStaffEmployment(
  request: Pick<CallableRequest<unknown>, 'auth' | 'data'>, db: Firestore, auth: Auth,
) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to manage staff.');
  const { uid, token } = request.auth;
  if (token.role !== 'admin' || !validId(token.nurseryId)) {
    throw new HttpsError('permission-denied', 'Only nursery administrators can manage staff.');
  }
  const data = object(request.data);
  const action = data.action;
  if (action === 'setLead') {
    only(data, ['action', 'staffId', 'classroomId']);
    return setLead(db, auth, token.nurseryId, uid, id(data.classroomId), data.staffId === null ? null : id(data.staffId));
  }
  let change: StaffChange;
  switch (action) {
    case 'create':
    case 'update': {
      only(data, ['action', ...(action === 'update' ? ['staffId'] : []), 'staff']);
      const staff = object(data.staff);
      only(staff, ['profile', 'status', 'assignedClassroomIds', 'authUid', 'requestProvisioning']);
      if (staff.requestProvisioning !== undefined && typeof staff.requestProvisioning !== 'boolean') {
        return invalid('Invalid provisioning request.');
      }
      change = {
        action, staffId: action === 'update' ? id(data.staffId) : undefined,
        profile: profile(staff.profile), status: status(staff.status),
        rooms: classrooms(staff.assignedClassroomIds),
        authUid: staff.authUid == null ? undefined : id(staff.authUid),
        requestProvisioning: staff.requestProvisioning === true,
      };
      break;
    }
    case 'assign':
      only(data, ['action', 'staffId', 'assignedClassroomIds']);
      change = { action, staffId: id(data.staffId), rooms: classrooms(data.assignedClassroomIds) };
      break;
    case 'setStatus':
      only(data, ['action', 'staffId', 'status']);
      change = { action, staffId: id(data.staffId), status: status(data.status) };
      break;
    default:
      return invalid('Unknown staff action.');
  }
  return changeStaff(db, auth, token.nurseryId, uid, change);
}

/** Trusted Auth pipeline input. Never expose this function as a callable. */
export interface StaffProvisioningCompletion {
  nurseryId: string;
  staffId: string;
  authUid: string;
  actorUid: string;
}

export function completeStaffProvisioning(db: Firestore, auth: Auth, approved: StaffProvisioningCompletion) {
  return changeStaff(db, auth, id(approved.nurseryId), id(approved.actorUid), {
    action: 'completeProvisioning', staffId: id(approved.staffId), authUid: id(approved.authUid),
  });
}

export const adminStaffEmployment = onCall((request) =>
  handleAdminStaffEmployment(request, getFirestore(), getAuth()));
