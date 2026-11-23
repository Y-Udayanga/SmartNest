const dayMillis = 86_400_000;
const nurseryOffsetMillis = 19_800_000;
const referenceId = /^[A-Za-z0-9_-]{1,128}$/;
const planId = /^[A-Za-z0-9]{20}$/;
const categories = new Set([
  'Language', 'Early Mathematics', 'Arts & Crafts', 'Music', 'Nature',
  'Physical Development', 'Social Learning', 'Sensory Play',
]);
const actions = new Set(['save', 'duplicate', 'complete', 'cancel', 'importApproved']);
const contentFields = [
  'title', 'category', 'theme', 'learningGoals', 'materials',
  'teachingMethod', 'stepActivities', 'teacherNotes',
];

export class LessonPlanError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

function fail(code, message) {
  throw new LessonPlanError(code, message);
}

function keys(value, allowed) {
  if (!value || typeof value !== 'object' || Array.isArray(value) ||
      Object.keys(value).some((field) => !allowed.includes(field))) {
    fail('invalid-argument', 'Unexpected lesson plan fields.');
  }
}

function text(value, max, required = false) {
  if (typeof value !== 'string' || value.length > max || (required && !value.trim())) {
    fail('invalid-argument', 'Check the lesson plan text fields.');
  }
  return value.trim();
}

function list(value, max, required = false) {
  if (!Array.isArray(value) || value.length > max || (required && !value.length)) {
    fail('invalid-argument', 'Check the learning goals, materials and activities.');
  }
  return value.map((entry) => text(entry, 250, true));
}

function content(input) {
  if (!categories.has(input.category)) fail('invalid-argument', 'Choose a lesson category.');
  return {
    title: text(input.title, 120, true),
    category: input.category,
    theme: text(input.theme, 160),
    learningGoals: list(input.learningGoals, 20, true),
    materials: list(input.materials, 30),
    teachingMethod: text(input.teachingMethod, 200),
    stepActivities: list(input.stepActivities, 30),
    teacherNotes: text(input.teacherNotes, 2000),
  };
}

function schedule(input) {
  const { startsAt, endsAt } = input;
  const day = (instant) => Math.floor((instant + nurseryOffsetMillis) / dayMillis);
  if (![startsAt, endsAt].every((time) => Number.isSafeInteger(time) &&
      time >= 0 && time <= 253402300799999 && time % 60_000 === 0) ||
      startsAt >= endsAt || day(startsAt) !== day(endsAt)) {
    fail('invalid-argument', 'Choose an end time after the start on the same nursery day.');
  }
  return { startsAt, endsAt, scheduleDay: day(startsAt) };
}

export function lessonTimesOverlap(start, end, otherStart, otherEnd) {
  return start < otherEnd && otherStart < end;
}

export function createLessonPlanMutation({ db, fromMillis, serverTimestamp, now = Date.now }) {
  return async ({ auth, data }) => {
    if (!auth?.uid) fail('unauthenticated', 'Sign in to manage lessons.');
    const { uid, token } = auth;
    const nurseryId = token?.nurseryId;
    if (token?.role !== 'teacher' || typeof nurseryId !== 'string' ||
        !referenceId.test(nurseryId)) {
      fail('permission-denied', 'Teacher access is required.');
    }
    keys(data, ['action', 'id', 'classId', 'revision', 'record', 'sourceId', 'aiResultId']);
    const { action, id, classId, revision, record, sourceId, aiResultId } = data;
    if (!actions.has(action) || typeof id !== 'string' || !planId.test(id) ||
        typeof classId !== 'string' || !referenceId.test(classId) ||
        !Number.isSafeInteger(revision) || revision < 0 ||
        (action === 'duplicate' ? typeof sourceId !== 'string' || !planId.test(sourceId) ||
          sourceId === id || revision !== 0 : sourceId !== undefined) ||
        (action === 'importApproved' ? typeof aiResultId !== 'string' ||
          !referenceId.test(aiResultId) || revision !== 0 : aiResultId !== undefined) ||
        ((action === 'complete' || action === 'cancel') && revision === 0)) {
      fail('invalid-argument', 'Invalid lesson plan reference.');
    }
    let proposed;
    if (action === 'save') {
      keys(record, [...contentFields, 'startsAt', 'endsAt', 'status']);
      if (!['draft', 'planned'].includes(record.status)) {
        fail('invalid-argument', 'Save a draft or schedule the lesson.');
      }
      proposed = { ...content(record), ...schedule(record), status: record.status };
    } else if (action === 'importApproved') {
      keys(record, ['startsAt', 'endsAt']);
      proposed = schedule(record);
    } else if (record !== undefined) {
      fail('invalid-argument', 'This action only accepts lesson references.');
    }

    const ref = db.doc('lesson_plans/' + id);
    const room = db.doc('classrooms/' + classId);
    const lock = room.collection('teacher_lesson_schedule').doc('lock');
    return db.runTransaction(async (transaction) => {
      const [profileDoc, roomDoc, planDoc] = await transaction.getAll(
        db.doc('users/' + uid), room, ref,
      );
      const profile = profileDoc.data();
      const classroom = roomDoc.data();
      if (profile?.role !== 'teacher' || profile.status !== 'active' ||
          profile.nurseryId !== nurseryId ||
          !Array.isArray(profile.assignedClassroomIds) ||
          !profile.assignedClassroomIds.includes(classId) || classroom?.nurseryId !== nurseryId) {
        fail('permission-denied', 'You are not assigned to this classroom.');
      }
      const owns = (plan) => plan?.teacherUid === uid && plan.nurseryId === nurseryId &&
        plan.classId === classId && plan.classroomId === classId;
      const current = planDoc.data();
      if (current && !owns(current)) fail('permission-denied', 'You do not own this lesson.');
      if ((current?.revision ?? 0) !== revision || (!current && revision !== 0)) {
        fail('aborted', 'This lesson changed. Reopen it and try again.');
      }
      if (current && !['draft', 'planned'].includes(current.status)) {
        fail('failed-precondition', 'Completed and cancelled lessons are final. Duplicate to reuse.');
      }
      const audit = serverTimestamp();
      let fields;
      if (action === 'duplicate') {
        const source = (await transaction.get(db.doc('lesson_plans/' + sourceId))).data();
        if (!owns(source)) fail('permission-denied', 'You do not own the source lesson.');
        fields = {
          ...content({ ...source, title: (source.title + ' (Copy)').slice(0, 120) }),
          startsAt: source.startsAt, endsAt: source.endsAt, scheduleDay: source.scheduleDay,
          status: 'draft', duplicatedFromId: sourceId,
        };
      } else if (action === 'importApproved') {
        const source = (await transaction.get(db.doc('ai_results/' + aiResultId))).data();
        if (source?.ownerUid !== uid || source.nurseryId !== nurseryId ||
            source.feature !== 'lesson_plan' || source.status !== 'approved') {
          fail('permission-denied', 'An approved lesson draft for this teacher is required.');
        }
        keys(source.sanitizedOutput, contentFields);
        fields = {
          ...content(source.sanitizedOutput), ...proposed, status: 'draft', aiResultId,
          startsAt: fromMillis(proposed.startsAt), endsAt: fromMillis(proposed.endsAt),
        };
      } else if (action === 'save') {
        fields = {
          ...proposed,
          startsAt: fromMillis(proposed.startsAt), endsAt: fromMillis(proposed.endsAt),
        };
      } else if (action === 'complete') {
        if (current.status !== 'planned' || current.startsAt.toMillis() > now()) {
          fail('failed-precondition', 'Only a planned lesson that has started can be completed.');
        }
        fields = { status: 'completed', completedAt: audit };
      } else {
        fields = { status: 'cancelled', cancelledAt: audit };
      }

      if (current?.status === 'planned' || fields.status === 'planned') {
        await transaction.get(lock);
        if (action === 'save' && fields.status === 'planned') {
          const scheduled = await transaction.get(db.collection('lesson_plans')
            .where('nurseryId', '==', nurseryId)
            .where('classId', '==', classId)
            .where('scheduleDay', '==', proposed.scheduleDay));
          const conflict = scheduled.docs.some((doc) => {
            const other = doc.data();
            return doc.id !== id && ['planned', 'completed'].includes(other.status) &&
              lessonTimesOverlap(proposed.startsAt, proposed.endsAt,
                other.startsAt.toMillis(), other.endsAt.toMillis());
          });
          if (conflict) fail('already-exists', 'Another lesson overlaps this classroom time.');
        }
        transaction.set(lock, { updatedAt: audit });
      }
      const update = { ...fields, updatedAt: audit, revision: revision + 1 };
      if (current) {
        transaction.update(ref, update);
      } else {
        transaction.create(ref, {
          ...update, teacherUid: uid, nurseryId, classId, classroomId: classId, createdAt: audit,
        });
      }
      return { id, revision: revision + 1, status: fields.status };
    });
  };
}
