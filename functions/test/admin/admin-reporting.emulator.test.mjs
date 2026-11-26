import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { createRequire } from 'node:module';
import { resolve } from 'node:path';
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

for (const variable of ['FIRESTORE_EMULATOR_HOST', 'FIREBASE_AUTH_EMULATOR_HOST']) {
  assert.match(process.env[variable] ?? '', /^(127\.0\.0\.1|localhost):\d+$/);
}
const projectId = 'demo-smartnest-reporting';
const app = initializeApp({ projectId });
const db = getFirestore(app), auth = getAuth(app);
const require = createRequire(import.meta.url);
const { handleAdminReporting } = require(resolve(process.env.SMARTNEST_REPORTING_MODULE ?? 'functions/lib/modules/admin/admin-reporting.js'));
const period = { start: '2026-11-01', end: '2026-11-30' };
const at = value => Timestamp.fromDate(new Date(value));
after(async () => { await db.terminate(); await deleteApp(app); });

async function account(uid, role, nurseryId) {
  const email = `${uid}@example.test`, password = 'fictional-password';
  await auth.createUser({ uid, email, password });
  await auth.setCustomUserClaims(uid, { role, nurseryId });
  const response = await fetch(`http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, returnSecureToken: true }),
  });
  assert.equal(response.status, 200);
  const { idToken } = await response.json();
  const token = await auth.verifyIdToken(idToken);
  return { uid, token, idToken };
}

test('verified admin reports reconcile individual records, pages and retained ledger history', { timeout: 120000 }, async () => {
  const admin = await account('report-admin', 'admin', 'north');
  const parent = await account('report-parent', 'parent', 'north');
  const teacher = await account('report-teacher', 'teacher', 'north');
  const outsider = await account('report-other', 'admin', 'south');
  const empty = await account('report-empty', 'admin', 'empty');
  const call = (auth, data) => handleAdminReporting({ auth, data: { ...period, ...data } }, db);
  const batch = db.batch();
  const put = (path, data) => batch.set(db.doc(path), data);
  put('classrooms/room-a', { nurseryId: 'north', status: 'active', capacity: 5 });
  put('classrooms/room-old', { nurseryId: 'north', status: 'archived', capacity: 30 });
  put('classrooms/south-room', { nurseryId: 'south', status: 'active', capacity: 99 });
  for (let i = 0; i < 105; i++) put(`students/student-${String(i).padStart(3, '0')}`, {
    nurseryId: 'north', status: i < 3 ? 'active' : 'inactive', classroomId: 'room-a',
    guardianUids: ['private-parent'], profile: { fullName: 'Fictional Child', enrollmentDate: at('2026-11-02T00:00:00Z') },
  });
  put('students/south-student', { nurseryId: 'south', status: 'active', classroomId: 'south-room' });
  put('staff/staff-a', { nurseryId: 'north', status: 'active', jobTitle: 'Nursery Teacher', assignedClassroomIds: ['room-a'] });
  put('staff/staff-b', { nurseryId: 'north', status: 'inactive', jobTitle: 'Nursery Teacher', assignedClassroomIds: [] });
  function invoice(id, status, amountMinor, paidMinor, month = '2026-11-01') {
    put(`fees/${id}`, { nurseryId: 'north', studentId: 'student-000', currency: 'LKR', status, amountMinor, paidMinor,
      dueAt: at('2020-01-01T00:00:00Z'), billingMonth: at(month + 'T00:00:00Z') });
  }
  function payment(id, key, amountMinor, instant, nurseryId = 'north') {
    put(`fees/${id}/transactions/${key}`, { nurseryId, studentId: 'student-000', invoiceId: id,
      currency: 'LKR', amountMinor, paymentAt: at(instant) });
  }
  invoice('partial', 'partiallyPaid', 10001, 3001);
  payment('partial', 'p0', 1000, '2026-10-30T00:00:00Z');
  payment('partial', 'p1', 2001, '2026-11-15T00:00:00Z');
  invoice('void', 'voided', 8000, 1234);
  payment('void', 'v1', 1234, '2026-11-01T00:00:00Z');
  invoice('old', 'paid', 555, 555, '2026-10-01');
  payment('old', 'o1', 555, '2026-10-31T18:30:00Z'); // Colombo Nov 1, inclusive
  invoice('next', 'paid', 999, 999, '2026-12-01');
  payment('next', 'n1', 999, '2026-11-30T18:30:00Z'); // Colombo Dec 1, excluded
  put('fees/foreign', { nurseryId: 'south', studentId: 'south-student', status: 'paid', amountMinor: 999999,
    paidMinor: 999999, currency: 'LKR', dueAt: at('2020-01-01T00:00:00Z'), billingMonth: at('2026-11-01T00:00:00Z') });
  payment('foreign', 'f1', 999999, '2026-11-15T00:00:00Z', 'south');
  await batch.commit();
  const summary = await call(admin, { action: 'summary' });
  assert.deepEqual(summary.enrollment, { total: 105, byStatus: { active: 3, inactive: 102 }, newInPeriod: 105 });
  assert.deepEqual(summary.staff.activeByJobTitle, { 'Nursery Teacher': 1 });
  assert.equal(summary.classrooms.capacity, 5);
  assert.equal(summary.classrooms.occupied, 3);
  assert.equal(summary.classrooms.available, 2);
  assert.deepEqual(summary.invoices, { count: 2, voidedCount: 1, billedMinor: 10001, paidMinor: 3001,
    outstandingMinor: 7000, overdueMinor: 7000, receiptsMinor: 2556, retainedVoidedMinor: 1234 });
  assert.equal(summary.observations.availability, 'unavailable');
  const ids = [], studentRows = [];
  let cursor = null;
  do {
    const page = await call(admin, { action: 'page', kind: 'students', pageSize: 23, ...(cursor ? { cursor } : {}) });
    studentRows.push(...page.rows); ids.push(...page.rows.map(r => r.id)); cursor = page.nextCursor;
  } while (cursor);
  assert.equal(new Set(ids).size, 105);
  assert.equal(ids.length, summary.enrollment.total);
  assert.equal(studentRows.filter(r => r.status === 'active').length, summary.classrooms.occupied);
  assert.equal(studentRows.some(r => 'guardianUids' in r || 'profile' in r), false);
  const ledger = await call(admin, { action: 'page', kind: 'transactions', pageSize: 1 });
  assert.equal(ledger.rows[0].id, 'o1');
  const next = await call(admin, { action: 'page', kind: 'transactions', pageSize: 1, cursor: ledger.nextCursor });
  assert.equal(next.rows[0].id, 'v1');
  const invoices = await call(admin, { action: 'page', kind: 'invoices' });
  assert.equal(invoices.rows.filter(r => r.status !== 'voided').reduce((sum, r) => sum + r.amountMinor, 0), summary.invoices.billedMinor);
  const roomRecords = await call(admin, { action: 'page', kind: 'classrooms' });
  assert.equal(roomRecords.rows.filter(r => r.status === 'active').reduce((sum, r) => sum + r.capacity, 0), summary.classrooms.capacity);
  const staffRecords = await call(admin, { action: 'page', kind: 'staff' });
  assert.equal(staffRecords.rows.length, summary.staff.total);
  const payments = await call(admin, { action: 'page', kind: 'transactions' });
  let applied = 0, retained = 0;
  for (const payment of payments.rows) {
    const invoice = (await db.doc('fees/' + payment.invoiceId).get()).data();
    if (invoice.status === 'voided') retained += payment.amountMinor;
    else applied += payment.amountMinor;
  }
  assert.equal(applied, summary.invoices.receiptsMinor);
  assert.equal(retained, summary.invoices.retainedVoidedMinor);
  await assert.rejects(call(admin, { action: 'page', kind: 'students', pageSize: 101 }), e => e.code === 'invalid-argument');
  await assert.rejects(call(admin, { action: 'page', kind: 'students', cursor: { path: 'staff/staff-a' } }), e => e.code === 'invalid-argument');
  for (const principal of [parent, teacher]) await assert.rejects(call(principal, { action: 'summary' }), e => e.code === 'permission-denied');
  await assert.rejects(call(undefined, { action: 'summary' }), e => e.code === 'unauthenticated');
  await assert.rejects(call(admin, { action: 'summary', nurseryId: 'south' }), e => e.code === 'invalid-argument');
  const foreign = await call(outsider, { action: 'page', kind: 'students' });
  assert.deepEqual(foreign.rows.map(r => r.id), ['south-student']);
  const noRecords = await call(empty, { action: 'summary' });
  assert.equal(noRecords.invoices.billedMinor, 0);
  assert.equal(noRecords.enrollment.total, 0);
  assert.equal(noRecords.observations.availability, 'unavailable');
  await assert.rejects(call(admin, { action: 'summary', start: '2024-01-01' }), e => e.code === 'invalid-argument');
  await db.doc('fees/partial').update({ paidMinor: 3002 });
  await assert.rejects(call(admin, { action: 'summary' }), e => e.code === 'failed-precondition');
  await db.doc('fees/partial').update({ paidMinor: 3001 });
  await db.doc('students/student-000').update({ status: 'inactive' });
  assert.equal((await call(admin, { action: 'summary' })).classrooms.occupied, 2);
});
