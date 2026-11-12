import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

const projectId = 'demo-smartnest-classrooms';
for (const variable of ['FIRESTORE_EMULATOR_HOST', 'FIREBASE_AUTH_EMULATOR_HOST']) {
  assert.match(process.env[variable] ?? '', /^(127\.0\.0\.1|localhost):\d+$/);
}
const functionsHost = process.env.SMARTNEST_TEST_FUNCTIONS_HOST ?? '127.0.0.1:5001';
assert.match(functionsHost, /^(127\.0\.0\.1|localhost):\d+$/);

const app = initializeApp({ projectId });
const auth = getAuth(app);
const db = getFirestore(app);
const password = 'fake-emulator-password';
after(async () => {
  await db.terminate();
  await deleteApp(app);
});

async function account(uid, role, nurseryId) {
  const email = `${uid}@example.test`;
  await auth.createUser({ uid, email, password });
  await auth.setCustomUserClaims(uid, { role, nurseryId });
  const response = await fetch(
    `http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake-key`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }),
    },
  );
  const payload = await response.json();
  assert.equal(response.status, 200, JSON.stringify(payload));
  assert.equal(typeof payload.idToken, 'string');
  return payload.idToken;
}

async function invoke(token, data, endpoint = 'adminClassroomManagement') {
  const response = await fetch(
    `http://${functionsHost}/${projectId}/us-central1/${endpoint}`,
    {
      method: 'POST',
      signal: AbortSignal.timeout(90000),
      headers: {
        'Content-Type': 'application/json',
        Connection: 'close',
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      },
      body: JSON.stringify({ data }),
    },
  );
  return response.json();
}

function draft(reference, room = 'north-room', guardians = ['north-parent']) {
  return {
    classroomId: room,
    guardianUids: guardians,
    status: 'active',
    profile: {
      studentDisplayId: reference,
      fullName: 'Example Child',
      dateOfBirth: '2022-01-11',
      enrollmentDate: '2026-01-11',
    },
  };
}

function room(name, capacity = 2, status = 'active') {
  return { name, roomNumber: name, capacity, status, ageGroup: '3 - 4 Years', emoji: '🌈' };
}

test('classroom and enrollment transactions preserve capacity and history under contention', async () => {
  const [admin, parent, otherAdmin] = await Promise.all([
    account('north-admin', 'admin', 'north'),
    account('north-parent', 'parent', 'north'),
    account('south-admin', 'admin', 'south'),
    account('lead-uid', 'teacher', 'north'),
    account('assistant-uid', 'teacher', 'north'),
    account('inactive-uid', 'teacher', 'north'),
  ]);
  for (const id of ['north', 'south']) await db.doc(`nurseries/${id}`).set({ name: id });
  for (const [id, uid, status] of [
    ['lead-staff', 'lead-uid', 'active'],
    ['assistant-staff', 'assistant-uid', 'active'],
    ['inactive-staff', 'inactive-uid', 'inactive'],
  ]) {
    await db.doc(`staff/${id}`).set({
      nurseryId: 'north', authUid: uid, status, jobRole: 'nurseryTeacher', assignedClassroomIds: [],
    });
  }

  const createRoom = (classroom, fields = {}) => ({ action: 'create', classroom, ...fields });
  assert.equal((await invoke(parent, createRoom(room('Oak')))).error.status, 'PERMISSION_DENIED');
  assert.equal((await invoke(admin, createRoom(room('Oak'), { nurseryId: 'south' }))).error.status, 'INVALID_ARGUMENT');
  assert.equal((await invoke(admin, createRoom(room('Oak'), { leadStaffId: 'inactive-staff' }))).error.status,
    'FAILED_PRECONDITION');
  const created = await invoke(admin, createRoom(room('Oak'), {
    leadStaffId: 'lead-staff', assistantStaffId: 'assistant-staff',
  }));
  assert.ok(created.result, JSON.stringify(created));
  const classroomId = created.result.classroomId;
  const classroom = db.doc(`classrooms/${classroomId}`);
  const opened = (await classroom.get()).data();
  assert.equal(opened.nurseryId, 'north');
  assert.equal(opened.leadTeacherUid, 'lead-uid');
  assert.equal(opened.assistantTeacherUid, 'assistant-uid');
  assert.deepEqual(opened.staffUids, ['lead-uid', 'assistant-uid']);
  assert.ok(opened.createdAt instanceof Timestamp);
  assert.equal(opened.createdBy, 'north-admin');
  assert.equal((await invoke(admin, createRoom(room('oAK')))).error.status, 'ALREADY_EXISTS');

  const setStatus = (id, status) => ({ action: 'setStatus', classroomId: id, status });
  const update = (id, profile) => ({ action: 'update', classroomId: id, classroom: profile });
  assert.equal((await invoke(otherAdmin, setStatus(classroomId, 'archived'))).error.status, 'NOT_FOUND');
  const duplicatePosition = await invoke(admin, { ...update(classroomId, room('Oak')), assistantStaffId: 'lead-staff' });
  assert.equal(duplicatePosition.error.status, 'INVALID_ARGUMENT');
  const target = (await invoke(admin, createRoom(room('Pine', 5)))).result.classroomId;
  const oneSeat = (await invoke(admin, createRoom(room('Elm', 1)))).result.classroomId;
  const raceRoom = (await invoke(admin, createRoom(room('Maple', 1)))).result.classroomId;

  const enroll = (reference, id) => invoke(admin, { action: 'create', student: draft(reference, id) },
    'adminStudentEnrollment');
  // Initialize the second callable runtime before testing transaction contention.
  assert.equal((await invoke(null, { action: 'create' }, 'adminStudentEnrollment')).error.status,
    'UNAUTHENTICATED');
  const parallel = await Promise.all([enroll('elm-a', oneSeat), enroll('elm-b', oneSeat)]);
  assert.equal(parallel.filter((entry) => entry.result).length, 1, JSON.stringify(parallel));
  assert.equal(parallel.find((entry) => entry.error).error.status, 'FAILED_PRECONDITION');
  assert.equal((await db.collection('students').where('classroomId', '==', oneSeat)
    .where('status', '==', 'active').get()).size, 1);

  const first = (await enroll('oak-a', classroomId)).result.studentId;
  const shrinkRace = await Promise.all([
    invoke(admin, update(classroomId, room('Oak', 1))),
    enroll('oak-b', classroomId),
  ]);
  assert.equal(shrinkRace.filter((entry) => entry.result).length, 1, JSON.stringify(shrinkRace));
  assert.equal(shrinkRace.find((entry) => entry.error).error.status, 'FAILED_PRECONDITION');
  const active = () => db.collection('students').where('nurseryId', '==', 'north')
    .where('classroomId', '==', classroomId).where('status', '==', 'active').get();
  assert.ok((await active()).size <= (await classroom.get()).get('capacity'));

  const archiveRace = await Promise.all([
    invoke(admin, setStatus(raceRoom, 'archived')),
    enroll('maple-a', raceRoom),
  ]);
  assert.equal(archiveRace.filter((entry) => entry.result).length, 1, JSON.stringify(archiveRace));
  assert.equal(archiveRace.find((entry) => entry.error).error.status, 'FAILED_PRECONDITION');

  assert.equal((await invoke(admin, setStatus(classroomId, 'maintenance'))).result.classroomId, classroomId);
  assert.equal((await invoke(admin, setStatus(classroomId, 'archived'))).error.status, 'FAILED_PRECONDITION');
  assert.equal((await enroll('oak-blocked', classroomId)).error.status, 'FAILED_PRECONDITION');
  const attendance = db.doc('attendance/oak-history');
  await attendance.set({ nurseryId: 'north', studentId: first, classroomId });
  for (const member of (await active()).docs) {
    const result = await invoke(admin, { action: 'setClassroom', studentId: member.id, classroomId: target },
      'adminStudentEnrollment');
    assert.equal(result.result.studentId, member.id);
  }
  assert.equal((await active()).size, 0);
  assert.equal((await invoke(admin, setStatus(classroomId, 'archived'))).result.classroomId, classroomId);
  const archived = (await classroom.get()).data();
  assert.equal(archived.status, 'archived');
  assert.equal(archived.archivedBy, 'north-admin');
  assert.ok(archived.archivedAt instanceof Timestamp);
  assert.deepEqual(archived.staffUids, []);
  assert.equal(archived.leadTeacherUid, undefined);
  assert.equal(archived.assistantTeacherUid, undefined);
  assert.deepEqual((await db.doc('staff/lead-staff').get()).get('assignedClassroomIds'), []);
  assert.deepEqual((await db.doc('staff/assistant-staff').get()).get('assignedClassroomIds'), []);
  assert.equal((await attendance.get()).get('classroomId'), classroomId);
  assert.equal((await db.doc(`students/${first}`).get()).get('classroomId'), target);
  assert.equal((await invoke(admin, setStatus(classroomId, 'active'))).result.classroomId, classroomId);
  assert.deepEqual((await classroom.get()).get('staffUids'), []);

  const direct = await fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/v1/projects/${projectId}/databases/(default)/documents/classrooms/${classroomId}`,
    { method: 'DELETE', headers: { Authorization: `Bearer ${admin}` } },
  );
  assert.equal(direct.status, 403);
});
