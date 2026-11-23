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

test('monthly report queries enforce classroom, author and month boundaries', async () => {
  const [teacher, colleague, admin, parent] = await Promise.all([
    createAccount('report-teacher'), createAccount('report-colleague'),
    createAccount('report-admin', 'admin'), createAccount('report-parent', 'parent'),
  ]);
  const classId = 'report-room';
  const nurseryId = 'nursery-a';
  const otherRoom = 'report-other-room';
  const month = '202512';
  const timestamp = (value) => ({ timestampValue: value });
  const scope = { nurseryId: stringValue(nurseryId), classId: stringValue(classId),
    teacherUid: stringValue(teacher.uid) };
  const put = (path, fields) => request(documents + '/' + path, 'PATCH', 'owner', { fields });
  const datasets = [
    { collection: 'attendance', date: 'date', classField: 'classroomId', own: false,
      start: '2025-12-01T00:00:00Z', end: '2026-01-01T00:00:00Z', before: '2025-11-30T00:00:00Z' },
    { collection: 'lesson_plans', date: 'startsAt', classField: 'classId', own: true,
      start: '2025-11-30T18:30:00Z', end: '2025-12-31T18:30:00Z', before: '2025-11-30T18:29:00Z' },
    { collection: 'observations', date: 'date', classField: 'classId', own: true,
      start: '2025-11-30T18:30:00Z', end: '2025-12-31T18:30:00Z', before: '2025-11-30T18:29:00Z' },
  ];
  await Promise.all([
    setProfile(teacher.uid, [classId]), setProfile(colleague.uid, [classId]),
    setProfile(admin.uid, [], { role: 'admin' }), setProfile(parent.uid, [], { role: 'parent' }),
    put('classrooms/' + classId, { nurseryId: scope.nurseryId }),
    put('classrooms/' + otherRoom, { nurseryId: scope.nurseryId }),
    ...datasets.flatMap(({ collection, date, classField, own, start, end, before }) => {
      const fields = { ...scope, [classField]: scope.classId, [date]: timestamp(start) };
      return [
        put(collection + '/report-in', fields),
        put(collection + '/report-before', { ...fields, [date]: timestamp(before) }),
        put(collection + '/report-end', { ...fields, [date]: timestamp(end) }),
        put(collection + '/report-other-class', { ...fields, [classField]: stringValue(otherRoom) }),
        put(collection + '/report-other-tenant', { ...fields, nurseryId: stringValue('nursery-b') }),
        ...(own ? [put(collection + '/report-colleague', { ...fields, teacherUid: stringValue(colleague.uid) })] : []),
      ];
    }),
  ]);
  const filter = (fieldPath, op, value) => ({ fieldFilter: { field: { fieldPath }, op, value } });
  const query = async (collectionId, token, filters, status = 200) => {
    const results = await request(documents + ':runQuery', 'POST', token, {
      structuredQuery: {
        from: [{ collectionId }],
        where: { compositeFilter: { op: 'AND', filters } },
      },
    }, status);
    if (status === 200) {
      return results.flatMap((row) => row.document ? [row.document.name.split('/').at(-1)] : []);
    }
  };
  const eq = (field, value) => filter(field, 'EQUAL', stringValue(value));
  for (const dataset of datasets) {
    const filters = [
      eq('nurseryId', nurseryId), eq(dataset.classField, classId),
      ...(dataset.own ? [eq('teacherUid', teacher.uid)] : []),
      filter(dataset.date, 'GREATER_THAN_OR_EQUAL', timestamp(dataset.start)),
      filter(dataset.date, 'LESS_THAN', timestamp(dataset.end)),
    ];
    assert.deepEqual(await query(dataset.collection, teacher.token, filters), ['report-in']);
    await query(dataset.collection, teacher.token, filters.filter((_, i) => i !== 1), 403);
    const empty = filters.slice(0, -2).concat(
      filter(dataset.date, 'GREATER_THAN_OR_EQUAL', timestamp('2026-03-01T00:00:00Z')),
      filter(dataset.date, 'LESS_THAN', timestamp('2026-04-01T00:00:00Z')),
    );
    assert.deepEqual(await query(dataset.collection, teacher.token, empty), []);
  }

  const id = teacher.uid + '_' + classId + '_' + month;
  const reflection = { mapValue: { fields: {
    whatWentWell: stringValue('Group reading worked well.'), challengesEncountered: stringValue(''),
    learningHighlights: stringValue(''), prioritiesNextMonth: stringValue(''), teacherNotes: stringValue(''),
  } } };
  const fields = { ...scope, month: stringValue(month), reflection };
  const write = (token, payload = fields, key = id, status = 200) =>
    request(documents + ':commit', 'POST', token, { writes: [{
      update: { name: 'projects/' + project + '/databases/(default)/documents/teacher_reports/' + key,
        fields: payload },
      updateTransforms: [{ fieldPath: 'updatedAt', setToServerValue: 'REQUEST_TIME' }],
    }] }, status);
  const reflectionQuery = [eq('nurseryId', nurseryId), eq('classId', classId),
    eq('teacherUid', teacher.uid), eq('month', month)];
  assert.deepEqual(await query('teacher_reports', teacher.token, reflectionQuery), []);
  await write(teacher.token, { ...fields, attendanceCount: { integerValue: '42' } }, id, 403);
  await write(teacher.token, { ...fields, classId: stringValue(otherRoom) },
    teacher.uid + '_' + otherRoom + '_' + month, 403);
  await write(teacher.token, fields, 'different-report-id', 403);
  await write(colleague.token, fields, id, 403);
  await write(teacher.token);
  await write(teacher.token);
  assert.deepEqual(await query('teacher_reports', teacher.token, reflectionQuery), [id]);
  const path = documents + '/teacher_reports/' + id;
  await request(path, 'GET', admin.token);
  await request(path, 'GET', parent.token, undefined, 403);
  await setProfile(teacher.uid, []);
  await write(teacher.token, fields, id, 403);
  await request(path, 'GET', teacher.token, undefined, 403);
});

test('observation drafts and staff notes are private and publication requires classroom assignment', async () => {
  const [teacher, parent, otherParent] = await Promise.all([
    createAccount('observation-teacher'),
    createAccount('observation-parent', 'parent'),
    createAccount('observation-other-parent', 'parent'),
  ]);
  const studentId = 'observation-student';
  const classroomId = 'observation-class';
  const nurseryId = 'nursery-a';
  const observationId = 'observation-fixture';
  const record = 'observations/' + observationId;
  const note = record + '/staff/notes';
  const name = (path) => 'projects/' + project + '/databases/(default)/documents/' + path;
  const commit = (writes, token = teacher.token, status = 200) =>
    request(documents + ':commit', 'POST', token, { writes }, status);
  const timestamp = (fieldPath) => ({ fieldPath, setToServerValue: 'REQUEST_TIME' });
  const integer = (value) => ({ integerValue: String(value) });
  const empty = { nullValue: null };
  await Promise.all([
    setProfile(teacher.uid, [classroomId]),
    setProfile(parent.uid, [], { role: 'parent' }),
    setProfile(otherParent.uid, [], { role: 'parent' }),
    request(documents + '/students/' + studentId, 'PATCH', 'owner', {
      fields: {
        nurseryId: stringValue(nurseryId),
        classroomId: stringValue(classroomId),
        status: stringValue('active'),
        guardianUids: { arrayValue: { values: [stringValue(parent.uid)] } },
      },
    }),
  ]);
  const fields = {
    nurseryId: stringValue(nurseryId),
    classroomId: stringValue(classroomId),
    classId: stringValue(classroomId),
    studentId: stringValue(studentId),
    teacherUid: stringValue(teacher.uid),
    title: stringValue('Building together'),
    categories: { arrayValue: { values: [stringValue('Social Interaction')] } },
    indicator: stringValue('practicing'),
    parentSummary: stringValue('Took turns.\nShared blocks.'),
    date: { timestampValue: '2025-01-01T00:00:00Z' },
    reviewStatus: stringValue('draft'),
    reviewedAt: empty,
    revision: integer(1),
  };
  const notes = (revision) => ({
    update: { name: name(note), fields: { notes: stringValue('Private staff notes'), revision: integer(revision) } },
  });
  const create = (overrides = {}) => ({
    update: { name: name(record), fields: { ...fields, ...overrides } },
    updateTransforms: [timestamp('createdAt'), timestamp('updatedAt')],
  });
  const patch = (fields, transforms = []) => ({
    update: { name: name(record), fields },
    updateMask: { fieldPaths: Object.keys(fields) },
    updateTransforms: [timestamp('updatedAt'), ...transforms],
  });
  const publish = (revision, overrides = {}) => patch({
    revision: integer(revision), reviewStatus: stringValue('published'), ...overrides,
  }, [timestamp('reviewedAt')]);
  const query = async (token, filters, status = 200) => request(documents + ':runQuery', 'POST', token, {
    structuredQuery: {
      from: [{ collectionId: 'observations' }],
      where: { compositeFilter: { op: 'AND', filters: Object.entries(filters).map(([fieldPath, value]) => ({
        fieldFilter: { field: { fieldPath }, op: 'EQUAL', value: stringValue(value) },
      })) } },
    },
  }, status);
  const parentFilters = { nurseryId, studentId, reviewStatus: 'published' };
  const visible = async () => (await query(parent.token, parentFilters))
    .flatMap((result) => result.document ? [result.document] : []);

  await commit([create({ reviewStatus: stringValue('published') }), notes(1)], teacher.token, 403);
  await commit([create({ diagnosisScore: integer(90) }), notes(1)], teacher.token, 403);
  await commit([create(), notes(1)], parent.token, 403);
  await commit([create()], teacher.token, 403);
  await commit([create(), notes(1)]);
  assert.equal((await query(teacher.token, { nurseryId, classId: classroomId, teacherUid: teacher.uid }))[0].document.name, name(record));
  assert.deepEqual(await visible(), []);
  await query(parent.token, { nurseryId, studentId }, 403);
  await request(documents + '/' + record, 'GET', parent.token, undefined, 403);
  await request(documents + '/' + note, 'GET', teacher.token);

  await setProfile(teacher.uid, []);
  await commit([publish(2)], teacher.token, 403);
  await setProfile(teacher.uid, [classroomId]);
  await commit([publish(2, { title: stringValue('Unreviewed replacement') })], teacher.token, 403);
  await commit([publish(2)]);
  const published = await visible();
  assert.deepEqual(published.map((doc) => doc.name), [name(record)]);
  assert.equal(published[0].fields.parentSummary.stringValue, fields.parentSummary.stringValue);
  assert.equal(published[0].fields.notes, undefined);
  await request(documents + '/' + note, 'GET', parent.token, undefined, 403);
  await query(otherParent.token, parentFilters, 403);

  await commit([patch({
    title: stringValue('Building and sharing'),
    reviewStatus: stringValue('draft'),
    reviewedAt: empty,
    revision: integer(3),
  }), notes(3)]);
  assert.deepEqual(await visible(), []);
  await commit([publish(4)]);
  assert.equal((await visible())[0].name, name(record));
});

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
const lessonCallable = process.env.SMARTNEST_TEST_LESSON_PLAN_URL;
const classroomCallable = process.env.SMARTNEST_TEST_CLASSROOM_URL;

test('classroom plans hand off once and meal publication stays scoped', {
  skip: !classroomCallable,
}, async () => {
  assert.match(classroomCallable, /^http:\/\/(localhost|127\.0\.0\.1):\d+\/demo-smartnest-teacher\/us-central1\/mutateTeacherClassroom$/);
  const [teacher, unassigned, parent, otherParent] = await Promise.all([
    createAccount('classroom-teacher'), createAccount('classroom-unassigned'),
    createAccount('meal-guardian', 'parent'), createAccount('meal-other-guardian', 'parent'),
  ]);
  const classId = 'ops-fixture-room';
  const studentId = 'ops-fixture-student';
  const nurseryId = 'nursery-a';
  const newId = () => crypto.randomUUID().replaceAll('-', '').slice(0, 20);
  const [id, lessonPlanId, wrongLessonId, firstItem, secondItem] = Array.from({ length: 5 }, newId);
  const planPath = documents + '/classroom_activities/' + id;
  const dailyPath = documents + '/daily_activities/' + id;
  const seedLesson = (id, room) => request(documents + '/lesson_plans/' + id, 'PATCH', 'owner', {
    fields: {
      nurseryId: stringValue(nurseryId), classId: stringValue(room),
      teacherUid: stringValue(teacher.uid), status: stringValue('planned'),
    },
  });
  await Promise.all([
    setProfile(teacher.uid, [classId]),
    setProfile(unassigned.uid, ['ops-other-room']),
    setProfile(parent.uid, [], { role: 'parent' }),
    setProfile(otherParent.uid, [], { role: 'parent' }),
    request(documents + '/classrooms/' + classId, 'PATCH', 'owner', {
      fields: { nurseryId: stringValue(nurseryId) },
    }),
    seedLesson(lessonPlanId, classId),
    seedLesson(wrongLessonId, 'ops-other-room'),
    seedDailyStudent(studentId, nurseryId, classId, [parent.uid]),
    seedDailyStudent('ops-other-student', nurseryId, 'ops-other-room', [otherParent.uid]),
  ]);
  const startsAt = Date.parse('2025-03-04T03:30:00Z');
  const endsAt = startsAt + 30 * 60_000;
  const record = {
    title: 'Paper shapes', description: 'Sort cutout shapes', category: 'Learning',
    startsAt, endsAt, lessonPlanId,
    learningObjectives: ['Name a circle'], materialsUsed: 'Paper',
    checklist: [{ id: firstItem, label: 'Cut shapes' }, { id: secondItem, label: 'Set tables' }],
  };
  const invoke = (data, token = teacher.token, status = 200) =>
    request(classroomCallable, 'POST', token, { data: { classId, ...data } }, status);
  const plan = { action: 'savePlan', id, revision: 0, record };
  await invoke({ ...plan, record: { ...record, lessonPlanId: wrongLessonId } }, teacher.token, 403);
  assert.deepEqual((await invoke(plan)).result, { id, revision: 1 });
  assert.deepEqual((await invoke(plan)).result, { id, revision: 1 });
  await request(planPath, 'GET', unassigned.token, undefined, 403);
  const check = (itemId, revision, checked = true, expected = false) => ({
    action: 'checkItem', id, revision, record: { itemId, checked, expected },
  });
  await Promise.all([invoke(check(firstItem, 1)), invoke(check(secondItem, 1))]);
  const checklist = (await request(planPath, 'GET', teacher.token)).fields.checklist.arrayValue.values;
  assert.deepEqual(checklist.map((item) => item.mapValue.fields.checked.booleanValue), [true, true]);
  await invoke(check(firstItem, 3, false, true));
  await invoke(check(firstItem, 1), teacher.token, 409);
  const handoff = { action: 'recordActivity', id, revision: 4 };
  await Promise.all([invoke(handoff), invoke(handoff)]);
  const daily = (await request(dailyPath, 'GET', teacher.token)).fields;
  assert.equal(daily.classroomActivityId.stringValue, id);
  assert.equal(daily.publicationStatus.stringValue, 'draft');
  assert.equal(daily.studentIds.arrayValue.values?.length ?? 0, 0);
  assert.equal((await request(planPath, 'GET', teacher.token)).fields.dailyActivityId.stringValue, id);
  if (dailyCallable) {
    await dailyMutation(teacher.token, { action: 'saveDraft', id, classId, revision: 1, record: {
      title: 'Paper circles', description: record.description, category: record.category,
      startsAt, endsAt, learningObjectives: record.learningObjectives,
      materialsUsed: record.materialsUsed, teacherNotes: '', participations: [],
    } });
    assert.equal((await request(dailyPath, 'GET', teacher.token)).fields.classroomActivityId.stringValue, id);
  }

  const date = '2025-03-04';
  const mealId = [nurseryId, studentId, date, 'lunch'].join('~');
  const mealPath = documents + '/meals/' + mealId;
  const timeline = documents + '/students/' + studentId + '/meal_timeline';
  const loadMeals = async (collectionId, token, filters, parentPath = documents, status = 200) =>
    request(parentPath + ':runQuery', 'POST', token, {
      structuredQuery: {
        from: [{ collectionId }],
        where: { compositeFilter: { op: 'AND', filters: Object.entries(filters).map(([fieldPath, value]) => ({
          fieldFilter: { field: { fieldPath }, op: 'EQUAL', value: stringValue(value) },
        })) } },
      },
    }, status);
  const publishedMeals = async (token = parent.token, status = 200) =>
    loadMeals('meal_timeline', token, { nurseryId, date }, documents + '/students/' + studentId, status);
  const meal = {
    action: 'saveMeal', revision: 0, record: {
      studentId, date, mealType: 'lunch', time: '12:15', foodItems: ['Rice'],
      consumptionStatus: 'some', dietNotes: 'Private dietary observation',
      parentNote: 'Ate some rice.', publicationStatus: 'draft',
    },
  };
  await invoke(meal, unassigned.token, 403);
  await invoke(meal, parent.token, 403);
  await invoke({ ...meal, record: { ...meal.record, studentId: 'ops-other-student' } }, teacher.token, 403);
  await invoke({ ...meal, record: { ...meal.record, date: '2025-02-30' } }, teacher.token, 400);
  await invoke(meal);
  const staffMeals = await loadMeals('meals', teacher.token, { nurseryId, classId, studentId, date });
  assert.equal(staffMeals[0].document.fields.dietNotes.stringValue, meal.record.dietNotes);
  assert.equal((await publishedMeals()).filter((row) => row.document).length, 0);
  const publish = { ...meal, revision: 1, record: { ...meal.record, publicationStatus: 'published' } };
  await invoke({ ...publish, record: { ...publish.record, consumptionStatus: 'notRecorded' } }, teacher.token, 400);
  assert.deepEqual((await invoke(publish)).result, { id: mealId, revision: 2 });
  const firstVersion = (await request(mealPath, 'GET', teacher.token)).fields;
  assert.deepEqual((await invoke(publish)).result, { id: mealId, revision: 2 });
  const repeated = (await request(mealPath, 'GET', teacher.token)).fields;
  assert.equal(repeated.updatedAt.timestampValue, firstVersion.updatedAt.timestampValue);
  const visible = (await publishedMeals())[0].document.fields;
  assert.equal(visible.consumptionStatus.stringValue, 'some');
  assert.equal(visible.parentNote.stringValue, meal.record.parentNote);
  assert.equal(visible.dietNotes, undefined);
  await publishedMeals(otherParent.token, 403);
  await request(mealPath, 'GET', parent.token, undefined, 403);
  await request(timeline + '/' + mealId, 'PATCH', teacher.token, { fields: visible }, 403);
  await setProfile(teacher.uid, []);
  await invoke({ ...meal, revision: 2 }, teacher.token, 403);
  await setProfile(teacher.uid, [classId]);
  await invoke({ ...meal, revision: 2 });
  assert.equal((await publishedMeals()).filter((row) => row.document).length, 0);
});

test('lesson callable validates lifecycle, classroom schedules and approved AI handoffs', {
  skip: !lessonCallable,
}, async () => {
  assert.match(lessonCallable, /^http:\/\/(localhost|127\.0\.0\.1):\d+\/demo-smartnest-teacher\/us-central1\/mutateTeacherLessonPlan$/);
  const [teacher, colleague, parent] = await Promise.all([
    createAccount('lesson-teacher'),
    createAccount('lesson-colleague'),
    createAccount('lesson-parent', 'parent'),
  ]);
  const classId = 'lesson-fixture-room';
  const otherClass = 'lesson-fixture-other-room';
  await Promise.all([
    setProfile(teacher.uid, [classId]),
    setProfile(colleague.uid, [classId]),
    setProfile(parent.uid, [], { role: 'parent' }),
    ...[classId, otherClass].map((room) => request(documents + '/classrooms/' + room,
      'PATCH', 'owner', { fields: { nurseryId: stringValue('nursery-a') } })),
    request(documents + '/classroom_activities/lesson-fixture-activity', 'PATCH', 'owner', {
      fields: { classId: stringValue(classId), status: stringValue('planned') },
    }),
  ]);
  const start = Date.parse('2025-01-01T03:30:00Z');
  const end = start + 45 * 60_000;
  const id = () => crypto.randomUUID().replaceAll('-', '').slice(0, 20);
  const firstId = id();
  const secondId = id();
  const content = {
    title: 'Story circle', category: 'Language', theme: 'Stories',
    learningGoals: ['Retell the story'], materials: ['Picture book'],
    teachingMethod: 'Read aloud', stepActivities: ['Turn pages'], teacherNotes: '',
  };
  const record = { ...content, startsAt: start, endsAt: end, status: 'planned' };
  const command = { action: 'save', id: firstId, revision: 0, classId, record };
  const invoke = (data, token = teacher.token, status = 200) =>
    request(lessonCallable, 'POST', token, { data }, status);
  const lesson = (lessonId, token = teacher.token, status = 200) =>
    request(documents + '/lesson_plans/' + lessonId, 'GET', token, undefined, status);
  await invoke({ ...command, classId: otherClass }, teacher.token, 403);
  await invoke({ ...command, teacherUid: colleague.uid }, teacher.token, 400);
  await invoke({ ...command, record: { ...record, endsAt: start } }, teacher.token, 400);
  await invoke({ ...command, record: { ...record, endsAt: end + 86_400_000 } }, teacher.token, 400);
  await request(documents + '/lesson_plans/' + firstId, 'PATCH', teacher.token, { fields: {} }, 403);
  assert.equal((await invoke(command)).result.status, 'planned');
  const original = await lesson(firstId);
  assert.equal(original.fields.teacherUid.stringValue, teacher.uid);
  assert.equal(original.fields.classroomId.stringValue, classId);
  await lesson(firstId, parent.token, 403);
  await lesson(firstId, colleague.token, 403);

  const overlap = { ...command, id: secondId, record: { ...record, startsAt: start + 60_000 } };
  await invoke(overlap, colleague.token, 409);
  const adjacent = { ...overlap, record: { ...record, startsAt: end, endsAt: end + 60_000 } };
  await invoke(adjacent, colleague.token);
  const revised = { ...command, revision: 1, record: { ...record, title: 'Updated story circle' } };
  await invoke(revised, colleague.token, 403);
  await invoke(revised);
  await invoke(revised, teacher.token, 409);
  const complete = { action: 'complete', id: firstId, revision: 2, classId };
  await setProfile(teacher.uid, []);
  await invoke(complete, teacher.token, 403);
  await setProfile(teacher.uid, [classId]);
  await invoke(complete);
  await invoke({ ...revised, revision: 3 }, teacher.token, 400);
  const completed = (await lesson(firstId)).fields;
  assert.equal(completed.createdAt.timestampValue, original.fields.createdAt.timestampValue);
  assert.ok(completed.completedAt.timestampValue);
  assert.equal(completed.title.stringValue, 'Updated story circle');
  assert.equal((await request(documents + '/classroom_activities/lesson-fixture-activity',
    'GET', 'owner')).fields.status.stringValue, 'planned');

  const duplicateId = id();
  const duplicate = { action: 'duplicate', id: duplicateId, sourceId: firstId, revision: 0, classId };
  assert.equal((await invoke(duplicate)).result.status, 'draft');
  await invoke({ action: 'complete', id: duplicateId, revision: 1, classId }, teacher.token, 400);
  await invoke({ action: 'cancel', id: duplicateId, revision: 1, classId });
  assert.equal((await lesson(duplicateId)).fields.status.stringValue, 'cancelled');

  const aiResultId = 'lesson-ai-fixture';
  const aiPath = documents + '/ai_results/' + aiResultId;
  const aiFields = (status, ownerUid) => ({
    ownerUid: stringValue(ownerUid), nurseryId: stringValue('nursery-a'),
    feature: stringValue('lesson_plan'), status: stringValue(status),
    sanitizedOutput: { mapValue: { fields: Object.fromEntries(Object.entries(content).map(
      ([key, value]) => [key, Array.isArray(value) ? { arrayValue: { values: value.map(stringValue) } }
        : stringValue(value)],
    )) } },
  });
  const importedId = id();
  const handoff = { action: 'importApproved', id: importedId, aiResultId, revision: 0, classId,
    record: { startsAt: start, endsAt: end } };
  await request(aiPath, 'PATCH', 'owner', { fields: aiFields('pending', teacher.uid) });
  await invoke(handoff, teacher.token, 403);
  await request(aiPath, 'PATCH', 'owner', { fields: aiFields('approved', colleague.uid) });
  await invoke(handoff, teacher.token, 403);
  await request(aiPath, 'PATCH', 'owner', { fields: aiFields('approved', teacher.uid) });
  await invoke({ ...handoff, record: { ...handoff.record, status: 'planned' } }, teacher.token, 400);
  assert.equal((await invoke(handoff)).result.status, 'draft');
  assert.equal((await lesson(importedId)).fields.aiResultId.stringValue, aiResultId);
  await invoke({ ...command, id: importedId, revision: 1 }, teacher.token, 409);

  const fresh = { ...record, startsAt: start + 86_400_000, endsAt: end + 86_400_000 };
  const results = await Promise.all([teacher, colleague].map(async ({ token }) => {
    const response = await fetch(lessonCallable, {
      method: 'POST',
      headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' },
      body: JSON.stringify({ data: { ...command, id: id(), record: fresh } }),
    });
    return response.status;
  }));
  assert.deepEqual(results.sort(), [200, 409]);
});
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
