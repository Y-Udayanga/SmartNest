const categories = new Set([
  'Learning', 'Creative Arts', 'Outdoor Play', 'Music', 'Storytelling',
  'Physical Activity', 'Social Skills', 'Rest',
]);
const participationStatuses = new Set([
  'participated', 'partiallyParticipated', 'didNotParticipate', 'notRecorded',
]);
const actions = new Set(['saveDraft', 'publish', 'retract']);
const referenceId = /^[A-Za-z0-9_-]{1,128}$/;
const activityId = /^[A-Za-z0-9]{20}$/;
const maxParticipants = 100;
const dayMillis = 86_400_000;
const nurseryOffsetMillis = 19_800_000;

export class DailyActivityError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

function fail(code, message) {
  throw new DailyActivityError(code, message);
}

function checkKeys(value, keys) {
  if (!value || typeof value !== 'object' || Array.isArray(value) ||
      Object.keys(value).some((key) => !keys.includes(key))) {
    fail('invalid-argument', 'Unexpected daily activity fields.');
  }
}

function boundedText(value, max, required = false) {
  if (typeof value !== 'string' || value.length > max || (required && !value.trim())) {
    fail('invalid-argument', 'Check the activity text fields.');
  }
  return value.trim();
}

export function normalizeRecord(record) {
  checkKeys(record, [
    'title', 'description', 'category', 'startsAt', 'endsAt', 'participations',
    'learningObjectives', 'materialsUsed', 'teacherNotes',
  ]);
  const { startsAt, endsAt, category, participations, learningObjectives } = record;
  if (!Number.isSafeInteger(startsAt) || !Number.isSafeInteger(endsAt) ||
      startsAt < 0 || endsAt > 253402300799999 || endsAt <= startsAt ||
      Math.floor((startsAt + nurseryOffsetMillis) / dayMillis) !==
        Math.floor((endsAt + nurseryOffsetMillis) / dayMillis)) {
    fail('invalid-argument', 'Choose an end time after the start on the same day.');
  }
  if (!categories.has(category) || !Array.isArray(participations) ||
      participations.length > maxParticipants || !Array.isArray(learningObjectives) ||
      learningObjectives.length > 6) {
    fail('invalid-argument', 'Check the category, objectives and participants.');
  }
  const students = new Set();
  const entries = participations.map((entry) => {
    checkKeys(entry, ['studentId', 'status', 'notes']);
    const { studentId, status } = entry;
    if (typeof studentId !== 'string' || !referenceId.test(studentId) ||
        students.has(studentId) || !participationStatuses.has(status)) {
      fail('invalid-argument', 'Check the selected participants.');
    }
    students.add(studentId);
    return { studentId, status, notes: boundedText(entry.notes, 500) };
  });

  return {
    title: boundedText(record.title, 120, true),
    description: boundedText(record.description, 2000, true),
    category,
    startsAt,
    endsAt,
    participations: entries,
    studentIds: [...students],
    learningObjectives: learningObjectives.map((value) => boundedText(value, 80, true)),
    materialsUsed: boundedText(record.materialsUsed, 500),
    teacherNotes: boundedText(record.teacherNotes, 1000),
  };
}

export function createDailyActivityMutation({ db, fromMillis, serverTimestamp }) {
  return async ({ auth, data }) => {
    if (!auth?.uid) fail('unauthenticated', 'Sign in to record a daily activity.');
    const { uid, token } = auth;
    const nurseryId = token?.nurseryId;
    if (token?.role !== 'teacher' || typeof nurseryId !== 'string' ||
        !referenceId.test(nurseryId)) {
      fail('permission-denied', 'Teacher access is required.');
    }
    checkKeys(data, ['action', 'id', 'classId', 'revision', 'record']);
    const { action, id, classId, revision } = data;
    if (!actions.has(action) || typeof id !== 'string' || !activityId.test(id) ||
        typeof classId !== 'string' || !referenceId.test(classId) ||
        !Number.isSafeInteger(revision) || revision < 0) {
      fail('invalid-argument', 'Invalid daily activity reference.');
    }
    if (action === 'retract' && data.record !== undefined) {
      fail('invalid-argument', 'Retract accepts only the activity reference.');
    }
    const record = action === 'retract' ? null : normalizeRecord(data.record);
    if (action === 'publish' && !record.studentIds.length) {
      fail('invalid-argument', 'Select at least one student before publishing.');
    }

    const ref = db.doc('daily_activities/' + id);
    const timeline = (studentId) =>
      db.doc('students/' + studentId + '/daily_activity_timeline/' + id);

    return db.runTransaction(async (transaction) => {
      const [profileSnapshot, classroomSnapshot, activitySnapshot] = await transaction.getAll(
        db.doc('users/' + uid), db.doc('classrooms/' + classId), ref,
      );
      const profile = profileSnapshot.data();
      const classroom = classroomSnapshot.data();
      if (profile?.role !== 'teacher' || profile.status !== 'active' ||
          profile.nurseryId !== nurseryId ||
          !Array.isArray(profile.assignedClassroomIds) ||
          !profile.assignedClassroomIds.includes(classId) ||
          classroom?.nurseryId !== nurseryId) {
        fail('permission-denied', 'You are not assigned to this classroom.');
      }
      const current = activitySnapshot.data();
      if (current && (current.authorUid !== uid || current.classId !== classId ||
          current.nurseryId !== nurseryId)) {
        fail('permission-denied', 'You do not own this classroom activity.');
      }
      if ((current?.revision ?? 0) !== revision) {
        fail('aborted', 'This activity has changed. Refresh recent activities and try again.');
      }
      const nextRevision = revision + 1;
      const updatedAt = serverTimestamp();
      if (action === 'retract') {
        if (current?.publicationStatus !== 'published') {
          fail('failed-precondition', 'Only published activities can be retracted.');
        }
        for (const studentId of current.studentIds) transaction.delete(timeline(studentId));
        transaction.update(ref, {
          publicationStatus: 'retracted', revision: nextRevision, updatedAt,
          retractedAt: updatedAt,
        });
        return { revision: nextRevision, publicationStatus: 'retracted' };
      }
      if (current?.publicationStatus === 'published') {
        fail('failed-precondition', 'Retract the published activity before editing it.');
      }
      if (record.studentIds.length) {
        const students = await transaction.getAll(
          ...record.studentIds.map((studentId) => db.doc('students/' + studentId)),
        );
        if (students.some((snapshot) => {
          const student = snapshot.data();
          return student?.nurseryId !== nurseryId || student.classroomId !== classId;
        })) {
          fail('permission-denied', 'Every participant must belong to this classroom.');
        }
      }

      const published = action === 'publish';
      const publicationStatus = published ? 'published' : current?.publicationStatus ?? 'draft';
      const startsAt = fromMillis(record.startsAt);
      const endsAt = fromMillis(record.endsAt);
      transaction.set(ref, {
        ...record, nurseryId, classId, authorUid: uid, startsAt, endsAt,
        ...(current?.classroomActivityId ? { classroomActivityId: current.classroomActivityId } : {}),
        publicationStatus, revision: nextRevision, updatedAt,
        createdAt: current?.createdAt ?? updatedAt,
        publishedAt: published ? updatedAt : current?.publishedAt ?? null,
        retractedAt: current?.retractedAt ?? null,
      });
      if (published) {
        for (const { studentId, status } of record.participations) {
          transaction.set(timeline(studentId), {
            nurseryId, studentId, title: record.title, description: record.description,
            category: record.category, startsAt, endsAt,
            participationStatus: status, learningObjectives: record.learningObjectives,
            publishedAt: updatedAt,
          });
        }
      }
      return { revision: nextRevision, publicationStatus };
    });
  };
}
