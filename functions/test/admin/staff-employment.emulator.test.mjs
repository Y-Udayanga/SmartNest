import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { createRequire } from 'node:module';
import { resolve } from 'node:path';
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

const projectId = 'demo-smartnest-staff';
for (const variable of ['FIRESTORE_EMULATOR_HOST', 'FIREBASE_AUTH_EMULATOR_HOST']) {
  assert.match(process.env[variable] ?? '', /^(127\.0\.0\.1|localhost):\d+$/);
}
const functionsHost = process.env.SMARTNEST_TEST_FUNCTIONS_HOST ?? '127.0.0.1:5001';
assert.match(functionsHost, /^(127\.0\.0\.1|localhost):\d+$/);
const require = createRequire(import.meta.url);
const { completeStaffProvisioning } = require(resolve(process.env.SMARTNEST_STAFF_MODULE ??
  'functions/lib/modules/admin/staff-employment.js'));

const app = initializeApp({ projectId });
const auth = getAuth(app);
const db = getFirestore(app);
const password = 'fake-emulator-password';
after(async () => {
  await db.terminate();
  await deleteApp(app);
});

async function account(uid, role, nurseryId, signIn = false) {
  const email = `${uid}@example.test`;
  await auth.createUser({ uid, email, password });
  await auth.setCustomUserClaims(uid, { role, nurseryId });
  if (!signIn) return;
  const response = await fetch(
    `http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake-key`,
    {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ email, password, returnSecureToken: true }),
    },
  );
  const result = await response.json();
  assert.equal(response.status, 200, JSON.stringify(result));
  return result.idToken;
}

async function invoke(token, data) {
  const response = await fetch(`http://${functionsHost}/${projectId}/us-central1/adminStaffEmployment`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: JSON.stringify({ data }),
  });
  return response.json();
}

const profile = {
  fullName: 'Example Educator', honorific: 'Ms.', jobRole: 'nurseryTeacher',
  email: 'example@example.test', joiningDate: '2025-01-11', yearsOfExperience: 3,
};

function draft(fields = {}, profileFields = {}) {
  return { status: 'active', assignedClassroomIds: [], profile: { ...profile, ...profileFields }, ...fields };
}

test('staff writes preserve employment and Auth boundaries through assignment and reload', async () => {
  const [admin, parent, otherAdmin] = await Promise.all([
    account('north-admin', 'admin', 'north', true),
    account('north-parent', 'parent', 'north', true),
    account('south-admin', 'admin', 'south', true),
    account('north-teacher', 'teacher', 'north'),
    account('invited-teacher', 'teacher', 'north'),
    account('south-teacher', 'teacher', 'south'),
  ]);

  for (const [room, nurseryId] of [['room-a', 'north'], ['room-b', 'north'], ['room-south', 'south']]) {
    await db.doc(`classrooms/${room}`).set({ nurseryId, status: 'active', staffUids: [] });
  }
  const create = (staff) => ({ action: 'create', staff });
  assert.equal((await invoke(null, create(draft()))).error.status, 'UNAUTHENTICATED');
  assert.equal((await invoke(parent, create(draft()))).error.status, 'PERMISSION_DENIED');
  assert.equal((await invoke(admin, create(draft({ nurseryId: 'south' })))).error.status, 'INVALID_ARGUMENT');
  assert.equal((await invoke(admin, create(draft({ authUid: 'south-teacher' })))).error.status, 'INVALID_ARGUMENT');
  assert.equal((await invoke(admin, create(draft({ authUid: 'north-parent' })))).error.status, 'INVALID_ARGUMENT');

  const concurrent = await Promise.all([
    invoke(admin, create(draft({ authUid: 'north-teacher' }))),
    invoke(admin, create(draft({ authUid: 'north-teacher' }))),
  ]);
  assert.equal(concurrent.filter((entry) => entry.result).length, 1, JSON.stringify(concurrent));
  assert.equal(concurrent.find((entry) => entry.error).error.status, 'ALREADY_EXISTS');
  const { staffId } = concurrent.find((entry) => entry.result).result;
  const staffRef = db.doc(`staff/${staffId}`);
  const created = (await staffRef.get()).data();
  assert.equal(created.authUid, 'north-teacher');
  assert.equal(created.nurseryId, 'north');
  assert.equal(created.createdBy, 'north-admin');
  assert.equal(created.jobTitle, 'Nursery Teacher');
  assert.ok(created.createdAt instanceof Timestamp);
  assert.equal(created.joiningDate.toDate().toISOString(), '2025-01-11T00:00:00.000Z');

  const assign = (assignedClassroomIds) => ({ action: 'assign', staffId, assignedClassroomIds });
  assert.equal((await invoke(otherAdmin, assign(['room-south']))).error.status, 'NOT_FOUND');
  assert.equal((await invoke(admin, assign(['room-south']))).error.status, 'FAILED_PRECONDITION');
  assert.equal((await invoke(admin, assign(['room-b', 'room-a']))).result.staffId, staffId);
  const lead = { action: 'setLead', staffId, classroomId: 'room-a' };
  assert.equal((await invoke(admin, lead)).result.staffId, staffId);

  // Read again through a fresh SDK instance, as a restarted client would.
  const reload = initializeApp({ projectId }, 'reload');
  const reloadedDb = getFirestore(reload);
  try {
    assert.deepEqual((await reloadedDb.doc(staffRef.path).get()).get('assignedClassroomIds'), ['room-b', 'room-a']);
    const classroom = await reloadedDb.doc('classrooms/room-a').get();
    assert.deepEqual(classroom.get('staffUids'), ['north-teacher']);
    assert.equal(classroom.get('leadTeacherUid'), 'north-teacher');
  } finally {
    await reloadedDb.terminate();
    await deleteApp(reload);
  }

  const edit = { action: 'update', staffId, staff: draft(
    { assignedClassroomIds: ['room-b', 'room-a'] }, { fullName: 'Edited Educator', jobRole: 'leadTeacher' },
  ) };
  assert.equal((await invoke(admin, edit)).result.staffId, staffId);
  assert.equal((await staffRef.get()).get('jobTitle'), 'Lead Teacher');
  assert.equal((await staffRef.get()).get('fullName'), 'Edited Educator');
  assert.deepEqual((await auth.getUser('north-teacher')).customClaims, { role: 'teacher', nurseryId: 'north' });

  await db.doc('classrooms/legacy-room').set({
    nurseryId: 'north', status: 'active', staffUids: ['north-teacher'], assistantTeacherUid: 'north-teacher',
  });
  const deactivate = { action: 'setStatus', staffId, status: 'inactive' };
  assert.equal((await invoke(admin, deactivate)).result.staffId, staffId);
  const inactive = await staffRef.get();
  assert.equal(inactive.get('status'), 'inactive');
  assert.equal(inactive.get('authUid'), 'north-teacher');
  assert.ok(inactive.get('deactivatedAt') instanceof Timestamp);
  assert.deepEqual(inactive.get('assignedClassroomIds'), []);
  assert.deepEqual((await db.doc('classrooms/room-a').get()).get('staffUids'), []);
  assert.equal((await db.doc('classrooms/room-a').get()).get('leadTeacherUid'), undefined);
  const legacyRoom = await db.doc('classrooms/legacy-room').get();
  assert.deepEqual(legacyRoom.get('staffUids'), []);
  assert.equal(legacyRoom.get('assistantTeacherUid'), undefined);
  assert.equal((await invoke(admin, assign(['room-a']))).error.status, 'FAILED_PRECONDITION');
  assert.equal((await invoke(admin, lead)).error.status, 'FAILED_PRECONDITION');
  assert.equal((await invoke(admin, create(draft({ authUid: 'north-teacher' })))).error.status, 'ALREADY_EXISTS');

  const invite = await invoke(admin, create(draft({ requestProvisioning: true },
    { email: 'invited-teacher@example.test', jobRole: 'administrator' })));
  assert.ok(invite.result, JSON.stringify(invite));
  const pendingId = invite.result.staffId;
  const pending = db.doc(`staff/${pendingId}`);
  assert.equal((await pending.get()).get('authUid'), null);
  assert.equal((await pending.get()).get('provisioning.status'), 'requested');
  const approved = { nurseryId: 'north', staffId: pendingId, authUid: 'invited-teacher', actorUid: 'auth-pipeline' };
  assert.equal((await invoke(admin, { action: 'completeProvisioning', ...approved })).error.status, 'INVALID_ARGUMENT');
  await assert.rejects(completeStaffProvisioning(db, auth, { ...approved, authUid: 'north-admin' }),
    { code: 'failed-precondition' });
  await completeStaffProvisioning(db, auth, approved);
  await completeStaffProvisioning(db, auth, approved);
  assert.equal((await pending.get()).get('authUid'), 'invited-teacher');
  assert.equal((await pending.get()).get('provisioning.status'), 'linked');
  assert.deepEqual((await auth.getUser('invited-teacher')).customClaims, { role: 'teacher', nurseryId: 'north' });

  for (const document of [`staff/${staffId}`, 'staffAuthLinks/north-teacher']) {
    const response = await fetch(
      `http://${process.env.FIRESTORE_EMULATOR_HOST}/v1/projects/${projectId}/databases/(default)/documents/${document}`,
      { method: 'DELETE', headers: { Authorization: `Bearer ${admin}` } },
    );
    assert.equal(response.status, 403);
  }
});
