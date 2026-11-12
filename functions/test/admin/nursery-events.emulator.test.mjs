import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { createRequire } from 'node:module';
import { resolve } from 'node:path';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

const projectId = 'demo-smartnest-events';
for (const variable of ['FIRESTORE_EMULATOR_HOST', 'FIREBASE_AUTH_EMULATOR_HOST']) {
  assert.match(process.env[variable] ?? '', /^(127\.0\.0\.1|localhost):\d+$/);
}
const functionsHost = process.env.SMARTNEST_TEST_FUNCTIONS_HOST ?? '127.0.0.1:5001';
assert.match(functionsHost, /^(127\.0\.0\.1|localhost):\d+$/);

const app = initializeApp({ projectId });
const auth = getAuth(app);
const db = getFirestore(app);
const password = 'fake-emulator-password';
const require = createRequire(import.meta.url);
const { eventTimestamp, eventLocalTime, handleAdminNurseryEvents, handleParentNurseryEvents,
  loadEventRsvpEligibility } = require(resolve(
    process.env.SMARTNEST_EVENTS_MODULE ?? 'functions/lib/modules/admin/nursery-events.js',
  ));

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

async function invoke(token, data, endpoint = 'adminNurseryEvents') {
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

function event(startsLocal, changes = {}) {
  const start = eventTimestamp(startsLocal);
  return {
    title: 'Nursery gathering', description: 'Bring a hat.', category: 'School Events',
    location: 'Main hall', timezone: 'Asia/Colombo',
    startsLocal, endsLocal: eventLocalTime(Timestamp.fromMillis(start.toMillis() + 3600000)),
    status: 'published', audience: 'nursery', classroomIds: [],
    rsvpEnabled: true, rsvpClosesLocal: eventLocalTime(Timestamp.fromMillis(start.toMillis() - 3600000)),
    ...changes,
  };
}

test('event schedules, current audiences, publication and RSVP eligibility remain tenant scoped', async () => {
  const [admin, southAdmin, parentA, parentB, teacher] = await Promise.all([
    account('north-admin', 'admin', 'north'),
    account('south-admin', 'admin', 'south'),
    account('parent-a', 'parent', 'north'),
    account('parent-b', 'parent', 'north'),
    account('north-teacher', 'teacher', 'north'),
  ]);
  for (const id of ['north', 'south']) await db.doc(`nurseries/${id}`).set({ name: id });
  for (const [id, nurseryId] of [['oak', 'north'], ['elm', 'north'], ['foreign', 'south']]) {
    await db.doc(`classrooms/${id}`).set({ nurseryId, status: 'active' });
  }
  await db.doc('students/a').set({ nurseryId: 'north', status: 'active', classroomId: 'oak', guardianUids: ['parent-a'] });
  await db.doc('students/b').set({ nurseryId: 'north', status: 'active', classroomId: 'elm', guardianUids: ['parent-b'] });
  await db.doc('students/old').set({ nurseryId: 'north', status: 'inactive', classroomId: 'elm', guardianUids: ['parent-a'] });
  const start = Timestamp.fromMillis(Math.floor((Date.now() + 7 * 86400000) / 60000) * 60000);
  const local = eventLocalTime(start);
  assert.equal(eventTimestamp('2030-01-02T09:30').toDate().toISOString(), '2030-01-02T04:00:00.000Z');
  const data = event(local);
  const create = (event) => ({ action: 'create', event });
  const call = (data, token = admin) => invoke(token, data, 'adminNurseryEvents');
  assert.equal((await call(create(data), null)).error.status, 'UNAUTHENTICATED');
  assert.equal((await call(create(data), parentA)).error.status, 'PERMISSION_DENIED');
  assert.equal((await call({ ...create(data), nurseryId: 'south' })).error.status, 'INVALID_ARGUMENT');
  assert.equal((await call(create({ ...data, timezone: 'UTC' }))).error.status, 'INVALID_ARGUMENT');
  assert.equal((await call(create({ ...data, contactEmail: 'private@example.test' }))).error.status, 'INVALID_ARGUMENT');
  assert.equal((await call(create({ ...data, startsLocal: '2026-02-30T09:00' }))).error.status, 'INVALID_ARGUMENT');
  assert.equal((await call(create(event('2020-01-01T09:00')))).error.status, 'FAILED_PRECONDITION');
  assert.equal((await call(create({ ...data, endsLocal: data.startsLocal }))).error.status, 'INVALID_ARGUMENT');
  for (const classroomId of ['missing', 'foreign']) {
    assert.equal((await call(create({ ...data, audience: 'classrooms', classroomIds: [classroomId] }))).error.status,
      'FAILED_PRECONDITION');
  }

  const nursery = (await call(create({ ...data, title: 'Nursery wide' }))).result.eventId;
  const a = (await call(create({ ...data, title: 'Oak families', audience: 'classrooms', classroomIds: ['oak'] }))).result.eventId;
  const b = (await call(create({ ...data, title: 'Elm families', audience: 'classrooms', classroomIds: ['elm'] }))).result.eventId;
  const draft = (await call(create({ ...data, title: 'Private draft', status: 'draft' }))).result.eventId;
  await call(create({ ...data, title: 'South event' }), southAdmin);
  const stored = (await db.doc(`events/${a}`).get()).data();
  assert.equal(stored.createdBy, 'north-admin');
  assert.equal(stored.organizer, 'north');
  assert.ok(stored.createdAt instanceof Timestamp);
  assert.equal(stored.startsAt.toMillis(), start.toMillis());
  assert.equal(stored.published, true);

  const range = {
    timezone: 'Asia/Colombo',
    fromLocal: eventLocalTime(Timestamp.fromMillis(start.toMillis() - 86400000)),
    untilLocal: eventLocalTime(Timestamp.fromMillis(start.toMillis() + 86400000)),
  };
  assert.equal((await invoke(null, range, 'parentNurseryEvents')).error.status, 'UNAUTHENTICATED');
  const feed = (token, request = range) => invoke(token, request, 'parentNurseryEvents');
  const first = (await feed(parentA)).result;
  assert.deepEqual(first.events.map((event) => event.id).sort(), [a, nursery].sort());
  assert.ok(first.events.every((event) => event.canRsvp));
  assert.ok(first.events.every((event) => !('createdBy' in event) && !('classroomIds' in event)));
  assert.deepEqual((await feed(parentB)).result.events.map((event) => event.id).sort(), [b, nursery].sort());
  assert.equal((await feed(teacher)).error.status, 'PERMISSION_DENIED');
  assert.equal((await feed(parentA, { ...range, classroomIds: ['elm'] })).error.status, 'INVALID_ARGUMENT');
  const page = (await feed(parentA, { ...range, pageSize: 1 })).result;
  assert.equal(page.events.length, 1);
  assert.ok(page.nextCursor);
  const next = (await feed(parentA, { ...range, pageSize: 1, cursor: page.nextCursor })).result;
  assert.equal(next.events.length, 1);
  assert.notEqual(next.events[0].id, page.events[0].id);
  assert.equal(next.nextCursor, null);

  const edited = { ...data, title: 'Updated Oak event', audience: 'classrooms', classroomIds: ['oak'] };
  assert.equal((await call({ action: 'update', eventId: a, event: edited })).result.eventId, a);
  assert.equal((await feed(parentA)).result.events.find((event) => event.id === a).title, edited.title);
  assert.equal((await call({ action: 'archive', eventId: a }, southAdmin)).error.status, 'NOT_FOUND');

  const decoded = await auth.verifyIdToken(parentA);
  const request = { auth: { uid: decoded.uid, token: decoded } };
  const eligibility = (id, now = Date.now()) => db.runTransaction(
    (tx) => loadEventRsvpEligibility(tx, db, request, id, now), { readOnly: true },
  );
  assert.equal((await eligibility(a)).uid, 'parent-a');
  await assert.rejects(eligibility(draft), { code: 'permission-denied' });
  await assert.rejects(eligibility(a, start.toMillis()), { code: 'permission-denied' });

  // A parent's current canonical classroom changes audience eligibility.
  await db.doc('students/a').update({ classroomId: 'elm' });
  assert.deepEqual((await feed(parentA)).result.events.map((event) => event.id).sort(), [b, nursery].sort());
  await assert.rejects(eligibility(a), { code: 'permission-denied' });
  assert.equal((await eligibility(b)).eventId, b);
  await db.doc('classrooms/elm').delete();
  assert.deepEqual((await feed(parentA)).result.events.map((event) => event.id), [nursery]);
  assert.equal((await call({ action: 'update', eventId: b,
    event: { ...data, audience: 'classrooms', classroomIds: ['elm'] } })).error.status, 'FAILED_PRECONDITION');
  await db.doc(`events/${b}/rsvps/parent-b`).set({ attending: true });
  assert.equal((await call({ action: 'archive', eventId: b })).result.eventId, b);
  assert.equal((await db.doc(`events/${b}`).get()).get('published'), false);
  assert.equal((await db.doc(`events/${b}/rsvps/parent-b`).get()).exists, true);

  // Existing past events retain editable descriptions, but cannot be rescheduled into the past.
  const adminToken = await auth.verifyIdToken(admin);
  const adminRequest = (data) => ({ data, auth: { uid: adminToken.uid, token: adminToken } });
  await handleAdminNurseryEvents(adminRequest({
    action: 'update', eventId: nursery, event: { ...data, title: 'Historical description' },
  }), db, () => start.toMillis() + 2 * 3600000);
  await assert.rejects(handleAdminNurseryEvents(adminRequest({
    action: 'update', eventId: nursery, event: event(eventLocalTime(
      Timestamp.fromMillis(start.toMillis() - 86400000))),
  }), db, () => start.toMillis() + 2 * 3600000), { code: 'failed-precondition' });
  const expired = await handleParentNurseryEvents({
    ...request, data: range,
  }, db, () => start.toMillis() + 2 * 3600000);
  assert.ok(expired.events.every((event) => event.canRsvp === false));

  const base = `http://${process.env.FIRESTORE_EMULATOR_HOST}/v1/projects/${projectId}/databases/(default)/documents`;
  const get = (path, token, method = 'GET') => fetch(base + path, {
    method, headers: { Authorization: `Bearer ${token}` },
  });
  assert.equal((await get(`/events/${nursery}`, parentA)).status, 403);
  assert.equal((await get(`/events/${nursery}`, admin)).status, 200);
  assert.equal((await get(`/events/${nursery}`, southAdmin)).status, 403);
  assert.equal((await get(`/events/${nursery}`, admin, 'DELETE')).status, 403);
  assert.equal((await get(`/events/${nursery}/rsvps/parent-a`, parentA, 'DELETE')).status, 403);
  assert.equal((await call({ action: 'archive', eventId: nursery })).result.eventId, nursery);
  assert.equal((await feed(parentA)).result.events.length, 0);
});
