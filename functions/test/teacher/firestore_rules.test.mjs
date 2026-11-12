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

const dailyCallable = process.env.SMARTNEST_TEST_DAILY_ACTIVITY_URL;
const dailyId = 'ActivityDailyTest001';
const dailyClass = 'daily-class';
const childId = 'daily-child';
const siblingId = 'daily-sibling';

async function seedDailyStudent(id, nurseryId, classroomId, guardians = []) {
  await request(documents + '/students/' + id, 'PATCH', 'owner', {
    fields: {
      nurseryId: stringValue(nurseryId),
      classroomId: stringValue(classroomId),
      status: stringValue('active'),
      guardianUids: { arrayValue: { values: guardians.map(stringValue) } },
    },
  });
}

function dailyRecord(participants) {
  return {
    title: 'Watercolour shapes',
    description: 'The class painted geometric shapes.',
    category: 'Creative Arts',
    startsAt: Date.parse('2026-01-15T04:00:00Z'),
    endsAt: Date.parse('2026-01-15T04:30:00Z'),
    learningObjectives: ['Creativity'],
    materialsUsed: 'Watercolours',
    teacherNotes: 'Private class note',
    participations: participants.map((studentId) => ({
      studentId,
      status: studentId === childId ? 'participated' : 'partiallyParticipated',
      notes: 'Private child note',
    })),
  };
}

async function dailyMutation(token, data, expected = 200) {
  return request(dailyCallable, 'POST', token, { data }, expected);
}

async function parentTimeline(token, studentId, expected = 200) {
  const result = await request(documents + '/students/' + studentId + ':runQuery', 'POST', token, {
    structuredQuery: {
      from: [{ collectionId: 'daily_activity_timeline' }],
      where: {
        compositeFilter: {
          op: 'AND',
          filters: [
            { fieldFilter: {
              field: { fieldPath: 'nurseryId' }, op: 'EQUAL',
              value: stringValue('nursery-a'),
            } },
            { fieldFilter: {
              field: { fieldPath: 'startsAt' }, op: 'GREATER_THAN_OR_EQUAL',
              value: timestampValue('2026-01-14T18:30:00Z'),
            } },
            { fieldFilter: {
              field: { fieldPath: 'startsAt' }, op: 'LESS_THAN',
              value: timestampValue('2026-01-15T18:30:00Z'),
            } },
          ],
        },
      },
      orderBy: [{ field: { fieldPath: 'startsAt' }, direction: 'ASCENDING' }],
    },
  }, expected);
  if (expected === 200) return result.flatMap(({ document }) => document ? [document.fields] : []);
}

test('daily activity callable enforces ownership and atomically publishes a private child timeline', {
  skip: !dailyCallable,
}, async () => {
  assert.match(dailyCallable, /^http:\/\/(localhost|127\.0\.0\.1):\d+\/demo-smartnest-teacher\/us-central1\/mutateTeacherDailyActivity$/);
  const [teacher, colleague, parent, otherParent, wrongNurseryAdmin] = await Promise.all([
    createAccount('daily-teacher'), createAccount('daily-colleague'),
    createAccount('daily-parent', 'parent'), createAccount('daily-other-parent', 'parent'),
    createAccount('daily-wrong-admin', 'admin', 'nursery-b'),
  ]);
  const classmates = Array.from({ length: 22 }, (_, index) => 'daily-classmate-' + index);
  await Promise.all([
    setProfile(teacher.uid, [dailyClass]),
    setProfile(colleague.uid, [dailyClass]),
    setProfile(parent.uid, [], { role: 'parent' }),
    setProfile(otherParent.uid, [], { role: 'parent' }),
    setProfile(wrongNurseryAdmin.uid, [], { role: 'admin', nurseryId: 'nursery-b' }),
    request(documents + '/classrooms/' + dailyClass, 'PATCH', 'owner', {
      fields: { nurseryId: stringValue('nursery-a') },
    }),
    seedDailyStudent(childId, 'nursery-a', dailyClass, [parent.uid]),
    seedDailyStudent(siblingId, 'nursery-a', dailyClass, [otherParent.uid]),
    seedDailyStudent('daily-wrong-class', 'nursery-a', 'daily-class-b'),
    seedDailyStudent('daily-wrong-nursery', 'nursery-b', dailyClass),
    ...classmates.map((studentId) => seedDailyStudent(studentId, 'nursery-a', dailyClass)),
  ]);

  const draft = {
    action: 'saveDraft', id: dailyId, classId: dailyClass, revision: 0,
    record: dailyRecord([childId, siblingId, ...classmates]),
  };
  const activityPath = documents + '/daily_activities/' + dailyId;
  await dailyMutation(null, draft, 401);
  await dailyMutation(parent.token, draft, 403);
  await dailyMutation(teacher.token, { ...draft, authorUid: colleague.uid }, 400);
  await dailyMutation(teacher.token, { ...draft, record: { ...draft.record, photoUrl: 'unapproved' } }, 400);
  await dailyMutation(teacher.token, { ...draft, record: dailyRecord([childId, childId]) }, 400);
  await dailyMutation(teacher.token, { ...draft, record: dailyRecord(['daily-wrong-class']) }, 403);
  await dailyMutation(teacher.token, { ...draft, record: dailyRecord(['daily-wrong-nursery']) }, 403);
  await dailyMutation(teacher.token, { ...draft, classId: 'daily-class-b' }, 403);
  await dailyMutation(teacher.token, { ...draft, action: 'publish', record: dailyRecord([]) }, 400);
  assert.deepEqual((await dailyMutation(teacher.token, draft)).result, {
    revision: 1, publicationStatus: 'draft',
  });
  await dailyMutation(teacher.token, draft, 409);
  const rawDraft = await request(activityPath, 'GET', teacher.token);
  assert.equal(rawDraft.fields.authorUid.stringValue, teacher.uid);
  assert.equal(rawDraft.fields.studentIds.arrayValue.values.length, 24);
  await request(activityPath, 'GET', colleague.token, undefined, 403);
  await request(activityPath, 'GET', parent.token, undefined, 403);
  await request(activityPath, 'GET', wrongNurseryAdmin.token, undefined, 403);
  await request(activityPath, 'PATCH', teacher.token, { fields: {} }, 403);
  assert.deepEqual(await parentTimeline(parent.token, childId), []);

  const edited = { ...draft, revision: 1, record: { ...draft.record, title: 'Edited shapes' } };
  await dailyMutation(colleague.token, edited, 403);
  assert.equal((await dailyMutation(teacher.token, edited)).result.revision, 2);
  const publish = { ...edited, action: 'publish', revision: 2 };
  assert.equal((await dailyMutation(teacher.token, publish)).result.publicationStatus, 'published');
  const timeline = await parentTimeline(parent.token, childId);
  assert.equal(timeline.length, 1);
  assert.equal(timeline[0].title.stringValue, 'Edited shapes');
  assert.equal(timeline[0].studentId.stringValue, childId);
  assert.equal(timeline[0].participationStatus.stringValue, 'participated');
  assert.deepEqual(Object.keys(timeline[0]).sort(), [
    'category', 'description', 'endsAt', 'learningObjectives', 'nurseryId',
    'participationStatus', 'publishedAt', 'startsAt', 'studentId', 'title',
  ]);
  assert.equal((await parentTimeline(otherParent.token, siblingId))[0].participationStatus.stringValue, 'partiallyParticipated');
  await parentTimeline(otherParent.token, childId, 403);
  await parentTimeline(parent.token, siblingId, 403);
  await request(activityPath, 'GET', parent.token, undefined, 403);
  await request(documents + '/students/' + childId + '/daily_activity_timeline/' + dailyId,
    'PATCH', teacher.token, { fields: timeline[0] }, 403);
  await dailyMutation(teacher.token, { ...edited, revision: 3 }, 400);

  const retract = { action: 'retract', id: dailyId, classId: dailyClass, revision: 3 };
  await setProfile(teacher.uid, []);
  await dailyMutation(teacher.token, retract, 403);
  await setProfile(teacher.uid, [dailyClass]);
  assert.equal((await dailyMutation(teacher.token, retract)).result.publicationStatus, 'retracted');
  assert.deepEqual(await parentTimeline(parent.token, childId), []);
  assert.deepEqual(await parentTimeline(otherParent.token, siblingId), []);
  const republish = { ...publish, revision: 4, record: dailyRecord([siblingId]) };
  await dailyMutation(teacher.token, republish);
  assert.deepEqual(await parentTimeline(parent.token, childId), []);
  assert.equal((await parentTimeline(otherParent.token, siblingId)).length, 1);

  await seedDailyStudent(siblingId, 'nursery-a', dailyClass);
  await parentTimeline(otherParent.token, siblingId, 403);
});
