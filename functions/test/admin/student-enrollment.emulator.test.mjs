import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

const projectId = 'demo-smartnest-enrollment';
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

async function invoke(token, data) {
  const response = await fetch(
    `http://${functionsHost}/${projectId}/us-central1/adminStudentEnrollment`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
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

test('callable enforces admin scope, guardian UIDs, capacity, edits and archive retention', async () => {
  const [admin, parent, foreignAdmin] = await Promise.all([
    account('north-admin', 'admin', 'north'),
    account('north-parent', 'parent', 'north'),
    account('south-admin', 'admin', 'south'),
    account('south-parent', 'parent', 'south'),
    account('north-second-parent', 'parent', 'north'),
  ]);
  for (const nurseryId of ['north', 'south']) {
    await db.doc(`nurseries/${nurseryId}`).set({ name: nurseryId });
    await db.doc(`classrooms/${nurseryId}-room`).set({ nurseryId, status: 'active', capacity: 1 });
  }
  await db.doc('classrooms/north-waitlist').set({ nurseryId: 'north', status: 'active', capacity: 4 });

  const create = (student) => ({ action: 'create', student });
  assert.equal((await invoke(null, create(draft('ref')))).error.status, 'UNAUTHENTICATED');
  assert.equal((await invoke(parent, create(draft('ref')))).error.status, 'PERMISSION_DENIED');
  assert.equal((await invoke(admin, { ...create(draft('ref')), nurseryId: 'south' })).error.status,
    'INVALID_ARGUMENT');
  for (const uid of ['south-parent', 'missing-parent', 'north-admin']) {
    assert.equal((await invoke(admin, create(draft('ref', 'north-room', [uid])))).error.status,
      'INVALID_ARGUMENT');
  }
  assert.equal((await invoke(admin, create(draft('ref', 'south-room')))).error.status,
    'FAILED_PRECONDITION');

  const concurrent = await Promise.all([
    invoke(admin, create(draft('Ref-1'))),
    invoke(admin, create(draft('Ref-2'))),
  ]);
  assert.equal(concurrent.filter((entry) => entry.result).length, 1, JSON.stringify(concurrent));
  assert.equal(concurrent.find((entry) => entry.error).error.status, 'FAILED_PRECONDITION');
  const studentId = concurrent.find((entry) => entry.result).result.studentId;
  const studentRef = db.doc(`students/${studentId}`);
  const created = (await studentRef.get()).data();
  assert.equal(created.createdBy, 'north-admin');
  assert.equal(created.nurseryId, 'north');
  assert.ok(created.createdAt instanceof Timestamp);
  assert.ok(created.profile.dateOfBirth instanceof Timestamp);
  assert.equal((await invoke(admin, create(draft(created.profile.studentDisplayId.toLowerCase(),
    'north-waitlist')))).error.status, 'ALREADY_EXISTS');

  const duplicateRace = await Promise.all([
    invoke(admin, create(draft('Race-Ref', 'north-waitlist'))),
    invoke(admin, create(draft('race-ref', 'north-waitlist'))),
  ]);
  assert.equal(duplicateRace.filter((entry) => entry.result).length, 1);
  assert.equal(duplicateRace.find((entry) => entry.error).error.status, 'ALREADY_EXISTS');

  const edit = {
    ...draft(created.profile.studentDisplayId, 'north-room', ['north-parent', 'north-second-parent']),
    profile: { ...draft(created.profile.studentDisplayId).profile, fullName: 'Edited Example' },
  };
  assert.equal((await invoke(foreignAdmin, { action: 'archive', studentId })).error.status, 'NOT_FOUND');
  assert.equal((await invoke(admin, { action: 'update', studentId, student: edit })).result.studentId,
    studentId);
  const updated = (await studentRef.get()).data();
  assert.equal(updated.profile.fullName, 'Edited Example');
  assert.deepEqual(updated.guardianUids, ['north-parent', 'north-second-parent']);
  assert.ok(updated.createdAt.isEqual(created.createdAt));
  assert.ok(updated.updatedAt instanceof Timestamp);

  const directWrite = await fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/v1/projects/${projectId}/databases/(default)/documents/students/${studentId}`,
    { method: 'DELETE', headers: { Authorization: `Bearer ${admin}` } },
  );
  assert.equal(directWrite.status, 403);

  const pending = { ...draft('Waiting'), status: 'pending' };
  const waitingId = (await invoke(admin, create(pending))).result.studentId;
  const activateWaiting = { action: 'setStatus', studentId: waitingId, status: 'active' };
  assert.equal((await invoke(admin, activateWaiting)).error.status, 'FAILED_PRECONDITION');

  const history = ['attendance', 'fees', 'observations'].map((name) => db.doc(`${name}/history`));
  await Promise.all(history.map((entry) => entry.set({ nurseryId: 'north', studentId })));
  assert.equal((await invoke(admin, { action: 'archive', studentId })).result.studentId, studentId);
  assert.equal((await invoke(admin, { action: 'archive', studentId })).result.studentId, studentId);
  const archived = (await studentRef.get()).data();
  assert.equal(archived.status, 'archived');
  assert.equal(archived.archivedBy, 'north-admin');
  assert.ok(archived.archivedAt instanceof Timestamp);
  assert.equal(archived.classroomId, created.classroomId);
  assert.deepEqual(archived.guardianUids, updated.guardianUids);
  assert.equal(archived.profile.fullName, 'Edited Example');
  for (const entry of history) assert.equal((await entry.get()).get('studentId'), studentId);
  assert.equal((await invoke(admin, { action: 'update', studentId, student: edit })).error.status,
    'FAILED_PRECONDITION');
  assert.equal((await invoke(admin, activateWaiting)).result.studentId, waitingId);
});
