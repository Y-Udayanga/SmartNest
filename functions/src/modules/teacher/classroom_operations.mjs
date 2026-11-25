import { createHash } from 'node:crypto';
import { normalizeRecord, DailyActivityError } from './daily_activity_service.mjs';

const refId = /^[A-Za-z0-9_-]{1,128}$/;
const autoId = /^[A-Za-z0-9]{20}$/;
const mealTypes = ['breakfast', 'morningSnack', 'lunch', 'afternoonSnack'];
const intake = ['all', 'most', 'some', 'none', 'notRecorded'];
const dayMillis = 86_400_000;
const offset = 19_800_000;

export class ClassroomOperationsError extends Error {
  constructor(code, message) {
    super(message);
    this.code = code;
  }
}

function fail(code, message) {
  throw new ClassroomOperationsError(code, message);
}

function validate(condition, message) {
  if (!condition) fail('invalid-argument', message);
}

function keys(value, allowed) {
  validate(value && typeof value === 'object' && !Array.isArray(value) &&
    Object.keys(value).every((key) => allowed.includes(key)), 'Unexpected classroom operation fields.');
}

function text(value, limit, required = false) {
  validate(typeof value === 'string' && value.length <= limit &&
    (!required || value.trim()), 'Check the text fields.');
  return value.trim();
}

function list(value, max, maxLength) {
  validate(Array.isArray(value) && value.length <= max, 'Too many list entries.');
  return value.map((entry) => text(entry, maxLength, true));
}

function normalizePlan(record) {
  keys(record, ['title', 'description', 'category', 'startsAt', 'endsAt',
    'lessonPlanId', 'checklist', 'learningObjectives', 'materialsUsed']);
  validate(record.lessonPlanId === null ||
    (typeof record.lessonPlanId === 'string' && autoId.test(record.lessonPlanId)),
  'Choose a lesson plan from this classroom.');
  validate(Array.isArray(record.checklist) && record.checklist.length <= 30,
    'Use up to 30 preparation items.');
  const ids = new Set();
  const checklist = record.checklist.map((item) => {
    keys(item, ['id', 'label']);
    validate(typeof item.id === 'string' && autoId.test(item.id) && !ids.has(item.id),
      'Preparation items need distinct IDs.');
    ids.add(item.id);
    return { id: item.id, label: text(item.label, 150, true) };
  });
  try {
    const { title, description, category, startsAt, endsAt, learningObjectives, materialsUsed } =
      normalizeRecord({
        title: record.title, description: record.description, category: record.category,
        startsAt: record.startsAt, endsAt: record.endsAt, participations: [],
        learningObjectives: record.learningObjectives, materialsUsed: record.materialsUsed,
        teacherNotes: '',
      });
    validate(startsAt % 60_000 === 0 && endsAt % 60_000 === 0, 'Choose minute-aligned times.');
    return { title, description, category, startsAt, endsAt, learningObjectives, materialsUsed,
      lessonPlanId: record.lessonPlanId, checklist };
  } catch (error) {
    if (error instanceof DailyActivityError) fail(error.code, error.message);
    throw error;
  }
}

function normalizeMeal(record, now) {
  keys(record, ['studentId', 'date', 'mealType', 'time', 'foodItems',
    'consumptionStatus', 'dietNotes', 'parentNote', 'publicationStatus']);
  const { studentId, date, mealType, time, consumptionStatus, publicationStatus } = record;
  validate(typeof studentId === 'string' && refId.test(studentId) &&
    mealTypes.includes(mealType) && intake.includes(consumptionStatus) &&
    ['draft', 'published'].includes(publicationStatus) &&
    typeof time === 'string' && /^([01]\d|2[0-3]):[0-5]\d$/.test(time), 'Check meal details.');
  const midnight = typeof date === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(date)
    ? Date.parse(date + 'T00:00:00.000Z') : NaN;
  validate(Number.isFinite(midnight) && new Date(midnight).toISOString().slice(0, 10) === date &&
    midnight >= 0 && midnight <= Math.floor((now + offset) / dayMillis) * dayMillis,
  'Choose a valid meal date through today.');
  validate(publicationStatus !== 'published' || consumptionStatus !== 'notRecorded',
    'Record actual consumption before publishing.');
  return {
    studentId, date, mealType, time, consumptionStatus, publicationStatus,
    foodItems: list(record.foodItems, 20, 100),
    dietNotes: text(record.dietNotes, 2000),
    parentNote: text(record.parentNote, 1000),
  };
}

function fingerprint(value) {
  return createHash('sha256').update(JSON.stringify(value)).digest('hex');
}

export function createClassroomOperations({ db, fromMillis, serverTimestamp, now = Date.now }) {
  return async ({ auth, data }) => {
    if (!auth?.uid) fail('unauthenticated', 'Sign in to manage your classroom.');
    const { uid, token } = auth;
    const nurseryId = token?.nurseryId;
    if (token?.role !== 'teacher' || typeof nurseryId !== 'string' || !refId.test(nurseryId)) {
      fail('permission-denied', 'Teacher access is required.');
    }
    keys(data, ['action', 'classId', 'id', 'revision', 'record']);
    const { action, classId, id, revision, record } = data;
    validate(['savePlan', 'checkItem', 'recordActivity', 'cancelPlan', 'saveMeal'].includes(action) &&
      typeof classId === 'string' && refId.test(classId) &&
      Number.isSafeInteger(revision) && revision >= 0 &&
      (action === 'saveMeal' ? id === undefined : typeof id === 'string' && autoId.test(id)),
    'Invalid classroom operation.');
    const meal = action === 'saveMeal' ? normalizeMeal(record, now()) : null;
    const plan = action === 'savePlan' ? normalizePlan(record) : null;
    if (action === 'checkItem') {
      keys(record, ['itemId', 'checked', 'expected']);
      validate(typeof record.itemId === 'string' && autoId.test(record.itemId) &&
        typeof record.checked === 'boolean' && typeof record.expected === 'boolean',
      'Invalid checklist update.');
    } else if (!meal && !plan) {
      validate(record === undefined, 'This action accepts only a plan reference.');
    }
    const key = meal ? [nurseryId, meal.studentId, meal.date, meal.mealType].join('~') : id;
    const ref = db.doc((meal ? 'meals/' : 'classroom_activities/') + key);
    const mutation = fingerprint([uid, action, revision, meal ?? plan]);

    return db.runTransaction(async (tx) => {
      const [profileSnap, classSnap, existing] = await tx.getAll(
        db.doc('users/' + uid), db.doc('classrooms/' + classId), ref,
      );
      const profile = profileSnap.data();
      if (profile?.role !== 'teacher' || profile.status !== 'active' ||
          profile.nurseryId !== nurseryId || !Array.isArray(profile.assignedClassroomIds) ||
          !profile.assignedClassroomIds.includes(classId) || classSnap.data()?.nurseryId !== nurseryId) {
        fail('permission-denied', 'You are not assigned to this classroom.');
      }
      const current = existing.data();
      if (current && (current.nurseryId !== nurseryId || current.classId !== classId ||
          (!meal && current.teacherUid !== uid))) {
        fail('permission-denied', 'This record belongs to another classroom or teacher.');
      }
      const result = (version) => ({ id: key, revision: version });
      const audit = serverTimestamp();
      if (meal) {
        const studentRef = db.doc('students/' + meal.studentId);
        const student = (await tx.get(studentRef)).data();
        if (student?.nurseryId !== nurseryId || student.classroomId !== classId ||
            student.status !== 'active') {
          fail('permission-denied', 'This student is not enrolled in the classroom.');
        }
        if (current?.lastMutation === mutation) return result(current.revision);
        if ((current?.revision ?? 0) !== revision) fail('aborted', 'Reload the latest meal before editing.');
        const { dietNotes, parentNote, ...publicFields } = meal;
        const projection = studentRef.collection('meal_timeline').doc(key);
        tx.set(ref, {
          ...meal, nurseryId, classId, classroomId: classId,
          teacherUid: current?.teacherUid ?? uid, updatedBy: uid, lastMutation: mutation,
          revision: revision + 1, createdAt: current?.createdAt ?? audit, updatedAt: audit,
          publishedAt: meal.publicationStatus === 'published' ? audit : null,
        });
        if (meal.publicationStatus === 'published') {
          tx.set(projection, { ...publicFields, nurseryId, parentNote, publishedAt: audit });
        } else if (current?.publicationStatus === 'published') {
          tx.delete(projection);
        }
        return result(revision + 1);
      }

      if (action === 'recordActivity' && current?.dailyActivityId === id) return result(current.revision);
      if (action !== 'checkItem' && current?.lastMutation === mutation) return result(current.revision);
      if (action !== 'savePlan' && !current) fail('not-found', 'The classroom plan does not exist.');
      if (current?.status === 'cancelled') fail('failed-precondition', 'This plan is cancelled.');
      if (action === 'checkItem') {
        const item = current.checklist.find((entry) => entry.id === record.itemId);
        if (!item) fail('aborted', 'This preparation item changed. Reload the plan.');
        if (item.checked === record.checked) return result(current.revision);
        if (item.checked !== record.expected || revision < (item.changedAtRevision ?? 0) ||
            revision > current.revision) {
          fail('aborted', 'This preparation item changed. Reload the plan.');
        }
        const next = current.revision + 1;
        tx.update(ref, {
          checklist: current.checklist.map((entry) => entry.id === record.itemId
            ? { ...entry, checked: record.checked, changedAtRevision: next } : entry),
          revision: next, updatedAt: audit,
        });
        return result(next);
      }
      if ((current?.revision ?? 0) !== revision) fail('aborted', 'Reload the latest classroom plan.');
      if (action === 'savePlan') {
        if (current?.dailyActivityId) fail('failed-precondition', 'The activity has already been recorded.');
        if (plan.lessonPlanId) {
          const lesson = (await tx.get(db.doc('lesson_plans/' + plan.lessonPlanId))).data();
          if (lesson?.nurseryId !== nurseryId || lesson.classId !== classId ||
              lesson.teacherUid !== uid || !['draft', 'planned', 'completed'].includes(lesson.status)) {
            fail('permission-denied', 'The linked lesson is unavailable in this classroom.');
          }
        }
        const oldItems = new Map((current?.checklist ?? []).map((item) => [item.id, item]));
        tx.set(ref, {
          ...plan, startsAt: fromMillis(plan.startsAt), endsAt: fromMillis(plan.endsAt),
          checklist: plan.checklist.map((item) => {
            const old = oldItems.get(item.id);
            return old?.label === item.label ? old
              : { ...item, checked: false, changedAtRevision: revision + 1 };
          }),
          nurseryId, classId, classroomId: classId, teacherUid: uid, status: 'planned',
          createdAt: current?.createdAt ?? audit, updatedAt: audit, revision: revision + 1,
          lastMutation: mutation,
        });
      } else if (action === 'cancelPlan') {
        if (current.dailyActivityId) fail('failed-precondition', 'This plan already has a daily record.');
        tx.update(ref, { status: 'cancelled', cancelledAt: audit, updatedAt: audit,
          revision: revision + 1, lastMutation: mutation });
      } else {
        const daily = db.doc('daily_activities/' + id);
        if ((await tx.get(daily)).exists) fail('already-exists', 'A daily record already uses this ID.');
        const { title, description, category, startsAt, endsAt, learningObjectives, materialsUsed } = current;
        tx.create(daily, {
          title, description, category, startsAt, endsAt, learningObjectives, materialsUsed,
          nurseryId, classId, authorUid: uid, classroomActivityId: id,
          studentIds: [], participations: [], teacherNotes: '', publicationStatus: 'draft',
          revision: 1, createdAt: audit, updatedAt: audit, publishedAt: null, retractedAt: null,
        });
        tx.update(ref, { dailyActivityId: id, status: 'recorded', recordedAt: audit,
          updatedAt: audit, revision: revision + 1, lastMutation: mutation });
      }
      return result(revision + 1);
    });
  };
}
