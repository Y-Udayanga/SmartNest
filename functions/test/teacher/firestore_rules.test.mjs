import assert from 'node:assert/strict';
import { test } from 'node:test';

const project = 'demo-smartnest-teacher';
const authHost = process.env.FIREBASE_AUTH_EMULATOR_HOST;
const firestoreHost = process.env.FIRESTORE_EMULATOR_HOST;

for (const host of [authHost, firestoreHost]) {
  assert.match(host ?? '', /^(localhost|127\.0\.0\.1):\d+$/);
}

const auth = 'http://' + authHost + '/identitytoolkit.googleapis.com/v1';
const documents =
  'http://' + firestoreHost + '/v1/projects/' + project +
  '/databases/(default)/documents';

async function request(url, method, token, body, expectedStatus = 200) {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers.Authorization = 'Bearer ' + token;
  const response = await fetch(url, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const data = await response.json();
  assert.equal(response.status, expectedStatus, JSON.stringify(data));
  return data;
}

async function setClaims(uid, role, nurseryId) {
  await request(auth + '/projects/' + project + '/accounts:update', 'POST', 'owner', {
    localId: uid,
    customAttributes: JSON.stringify({ role, nurseryId }),
  });
}

async function createAccount(label, role = 'teacher', nurseryId = 'nursery-a') {
  const credentials = {
    email: label + '-' + crypto.randomUUID() + '@example.test',
    password: 'fictional-test-password',
    returnSecureToken: true,
  };
  const { localId: uid } = await request(
    auth + '/accounts:signUp?key=fake-key', 'POST', null, credentials,
  );
  await setClaims(uid, role, nurseryId);
  const signIn = async () => (await request(
    auth + '/accounts:signInWithPassword?key=fake-key', 'POST', null, credentials,
  )).idToken;
  return { uid, token: await signIn(), signIn };
}

const stringValue = (value) => ({ stringValue: value });

function setProfile(uid, ids, options = {}, token = 'owner', status = 200) {
  return request(documents + '/users/' + uid, 'PATCH', token, {
    fields: {
      nurseryId: stringValue(options.nurseryId ?? 'nursery-a'),
      role: stringValue(options.role ?? 'teacher'),
      status: stringValue(options.status ?? 'active'),
      assignedClassroomIds: { arrayValue: { values: ids.map(stringValue) } },
    },
  }, status);
}

function setStudent(id, nurseryId, classroomId) {
  return request(documents + '/students/' + id, 'PATCH', 'owner', {
    fields: {
      nurseryId: stringValue(nurseryId),
      classroomId: stringValue(classroomId),
      status: stringValue('active'),
      profile: { mapValue: { fields: { fullName: stringValue('Fixture ' + id) } } },
    },
  });
}

async function queryStudents(token, nurseryId, classroomId, status = 200) {
  const filters = Object.entries({ nurseryId, classroomId })
    .filter(([, value]) => value !== undefined)
    .map(([fieldPath, value]) => ({
      fieldFilter: {
        field: { fieldPath },
        op: 'EQUAL',
        value: stringValue(value),
      },
    }));
  const results = await request(documents + ':runQuery', 'POST', token, {
    structuredQuery: {
      from: [{ collectionId: 'students' }],
      where: { compositeFilter: { op: 'AND', filters } },
    },
  }, status);
  if (status === 200) {
    return results.flatMap((result) =>
      result.document ? [result.document.name.split('/').at(-1)] : [],
    );
  }
}

test('teacher roster access respects assignment, nursery and role', async () => {
  await Promise.all([
    setStudent('student-a', 'nursery-a', 'class-a'),
    setStudent('student-b', 'nursery-a', 'class-b'),
    setStudent('student-c', 'nursery-a', 'class-c'),
    setStudent('student-other', 'nursery-b', 'class-a'),
  ]);
  const { uid, token, signIn } = await createAccount('teacher');
  await setProfile(uid, ['class-a', 'class-b']);

  await request(documents + '/users/' + uid, 'GET', token);
  assert.deepEqual(await queryStudents(token, 'nursery-a', 'class-a'), ['student-a']);
  assert.deepEqual(await queryStudents(token, 'nursery-a', 'class-b'), ['student-b']);
  await queryStudents(token, 'nursery-a', 'class-c', 403);
  await queryStudents(token, 'nursery-b', 'class-a', 403);
  await queryStudents(token, undefined, 'class-a', 403);
  await queryStudents(token, 'nursery-a', undefined, 403);
  await request(documents + '/students/student-other', 'GET', token, undefined, 403);
  await setProfile(uid, ['class-a', 'class-b', 'class-c'], {}, token, 403);
  await request(documents + '/students/student-a', 'PATCH', token, {
    fields: { nurseryId: stringValue('nursery-b') },
  }, 403);

  await setProfile(uid, []);
  const ownProfile = await request(documents + '/users/' + uid, 'GET', token);
  assert.deepEqual(ownProfile.fields.assignedClassroomIds.arrayValue.values ?? [], []);
  await queryStudents(token, 'nursery-a', 'class-a', 403);

  await setProfile(uid, ['class-a'], { nurseryId: 'nursery-b' });
  await queryStudents(token, 'nursery-a', 'class-a', 403);
  await queryStudents(token, 'nursery-b', 'class-a', 403);

  await setProfile(uid, ['class-a'], { role: 'parent' });
  await queryStudents(token, 'nursery-a', 'class-a', 403);
  await setProfile(uid, ['class-a'], { status: 'inactive' });
  await queryStudents(token, 'nursery-a', 'class-a', 403);

  await setProfile(uid, ['class-a']);
  await setClaims(uid, 'parent', 'nursery-a');
  await queryStudents(await signIn(), 'nursery-a', 'class-a', 403);
});
