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

const timestampValue = (timestampValue) => ({ timestampValue });
const nullValue = { nullValue: null };
const registerDate = '2026-01-15T00:00:00.000Z';
const registerClass = 'attendance-a';

function attendanceWrite(uid, studentId, status, options = {}) {
  const nurseryId = options.nurseryId ?? 'nursery-a';
  const classroomId = options.classroomId ?? registerClass;
  const date = options.date ?? registerDate;
  const day = date.slice(0, 10).replaceAll('-', '');
  const id = options.id ?? [nurseryId, classroomId, day, studentId].join('~');
  return {
    update: {
      name: new URL(documents).pathname.slice(4) + '/attendance/' + id,
      fields: {
        nurseryId: stringValue(nurseryId),
        classroomId: stringValue(classroomId),
        studentId: stringValue(studentId),
        date: timestampValue(date),
        status: stringValue(status),
        arrivalTime: options.arrivalTime ? stringValue(options.arrivalTime) : nullValue,
        absenceReason: options.absenceReason ? stringValue(options.absenceReason) : nullValue,
        teacherNote: options.teacherNote ? stringValue(options.teacherNote) : nullValue,
        authorUid: stringValue(uid),
      },
    },
    updateTransforms: [{ fieldPath: 'updatedAt', setToServerValue: 'REQUEST_TIME' }],
  };
}

function commitAttendance(token, writes, expected = 200) {
  return request(documents + ':commit', 'POST', token, { writes }, expected);
}

async function queryRegister(token, classroomId, status = 200) {
  const constraints = {
    nurseryId: stringValue('nursery-a'),
    date: timestampValue(registerDate),
  };
  if (classroomId) constraints.classroomId = stringValue(classroomId);
  const results = await request(documents + ':runQuery', 'POST', token, {
    structuredQuery: {
      from: [{ collectionId: 'attendance' }],
      where: {
        compositeFilter: {
          op: 'AND',
          filters: Object.entries(constraints).map(([fieldPath, value]) => ({
            fieldFilter: { field: { fieldPath }, op: 'EQUAL', value },
          })),
        },
      },
    },
  }, status);
  if (status === 200) {
    return new Map(results.flatMap(({ document }) => document
      ? [[document.fields.studentId.stringValue, document.fields]]
      : []));
  }
}

test('attendance writes are deterministic, atomic per batch, and scoped', async () => {
  const studentIds = Array.from({ length: 10 }, (_, i) => 'attendance-student-' + i);
  await Promise.all([
    ...studentIds.map((id) => setStudent(id, 'nursery-a', registerClass)),
    setStudent('attendance-other-class', 'nursery-a', 'attendance-b'),
    setStudent('attendance-other-nursery', 'nursery-b', registerClass),
  ]);
  const { uid, token, signIn } = await createAccount('attendance-teacher');
  await setProfile(uid, [registerClass]);

  const writes = studentIds.map((id, i) => {
    if (i === 0) return attendanceWrite(uid, id, 'late', {
      arrivalTime: '09:15', teacherNote: 'Parent called ahead',
    });
    if (i === 1) return attendanceWrite(uid, id, 'absent', { absenceReason: 'Family travel' });
    if (i === 2) return attendanceWrite(uid, id, 'excused');
    if (i === 3) return attendanceWrite(uid, id, 'unmarked');
    return attendanceWrite(uid, id, 'present');
  });
  await commitAttendance(token, writes);
  await commitAttendance(token, writes);
  const register = await queryRegister(token, registerClass);
  assert.equal(register.size, 10);
  assert.equal(register.get(studentIds[0]).status.stringValue, 'late');
  assert.equal(register.get(studentIds[0]).arrivalTime.stringValue, '09:15');
  assert.equal(register.get(studentIds[0]).teacherNote.stringValue, 'Parent called ahead');
  assert.equal(register.get(studentIds[1]).status.stringValue, 'absent');
  assert.equal(register.get(studentIds[1]).arrivalTime.nullValue, null);
  assert.equal(register.get(studentIds[1]).absenceReason.stringValue, 'Family travel');
  assert.equal(register.get(studentIds[2]).status.stringValue, 'excused');
  assert.equal(register.get(studentIds[3]).status.stringValue, 'unmarked');
  assert.equal(register.get(studentIds[0]).authorUid.stringValue, uid);
  assert.ok(register.get(studentIds[0]).updatedAt.timestampValue);

  await queryRegister(token, undefined, 403);
  await queryRegister(token, 'attendance-b', 403);
  for (const forged of [
    attendanceWrite('forged-uid', studentIds[0], 'absent'),
    attendanceWrite(uid, studentIds[0], 'present', { id: 'duplicate' }),
    attendanceWrite(uid, studentIds[0], 'absent', { arrivalTime: '09:15' }),
    attendanceWrite(uid, studentIds[0], 'late', { arrivalTime: '25:15' }),
    attendanceWrite(uid, studentIds[0], 'unknown'),
    attendanceWrite(uid, studentIds[0], 'present', { date: '2099-01-01T00:00:00Z' }),
    attendanceWrite(uid, studentIds[0], 'present', { date: '2026-01-15T10:00:00Z' }),
    attendanceWrite(uid, 'attendance-other-class', 'present'),
    attendanceWrite(uid, 'attendance-other-class', 'present', { classroomId: 'attendance-b' }),
    attendanceWrite(uid, 'attendance-other-nursery', 'present'),
    attendanceWrite(uid, 'attendance-other-nursery', 'present', { nurseryId: 'nursery-b' }),
  ]) {
    await commitAttendance(token, [forged], 403);
  }
  const falseTimestamp = attendanceWrite(uid, studentIds[0], 'present');
  delete falseTimestamp.updateTransforms;
  falseTimestamp.update.fields.updatedAt = timestampValue(registerDate);
  await commitAttendance(token, [falseTimestamp], 403);

  await commitAttendance(token, [
    attendanceWrite(uid, studentIds[0], 'absent'),
    attendanceWrite(uid, 'attendance-other-class', 'present'),
  ], 403);
  assert.equal((await queryRegister(token, registerClass)).get(studentIds[0]).status.stringValue, 'late');

  await setProfile(uid, []);
  await commitAttendance(token, [writes[0]], 403);
  await setProfile(uid, [registerClass], { role: 'parent' });
  await commitAttendance(token, [writes[0]], 403);
  await setProfile(uid, [registerClass]);
  await setClaims(uid, 'parent', 'nursery-a');
  await commitAttendance(await signIn(), [writes[0]], 403);
});
