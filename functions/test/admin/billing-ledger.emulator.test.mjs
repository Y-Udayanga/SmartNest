import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { createRequire } from 'node:module';
import { resolve } from 'node:path';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';

const projectId = 'demo-smartnest-billing';
for (const variable of ['FIRESTORE_EMULATOR_HOST', 'FIREBASE_AUTH_EMULATOR_HOST']) {
  assert.match(process.env[variable] ?? '', /^(127\.0\.0\.1|localhost):\d+$/);
}
const functionsHost = process.env.SMARTNEST_TEST_FUNCTIONS_HOST ?? '127.0.0.1:5001';
assert.match(functionsHost, /^(127\.0\.0\.1|localhost):\d+$/);
const require = createRequire(import.meta.url);
const { handleAdminBilling } = require(resolve(
  process.env.SMARTNEST_BILLING_MODULE ?? 'functions/lib/modules/admin/billing-ledger.js',
));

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
    `http://${functionsHost}/${projectId}/us-central1/adminBilling`,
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

function invoice(studentId = 'student-north') {
  return {
    title: 'Nursery fee', dueAt: '2027-01-20',
    charges: {
      studentId, feeType: 'tuition', billingPeriod: 'January 2027', billingMonth: '2027-01-01',
      lineItems: [{ title: 'Tuition', amountMinor: 10000 }], discountMinor: 500,
    },
  };
}

function payment(invoiceId, key, amountMinor, referenceNumber = '') {
  return {
    action: 'pay', invoiceId, idempotencyKey: key, amountMinor,
    paymentMethod: 'Cash', paymentAt: '2026-01-20', referenceNumber,
  };
}

function firestore(path, token, method = 'GET', body) {
  const base = `http://${process.env.FIRESTORE_EMULATOR_HOST}/v1/projects/${projectId}/databases/(default)/documents`;
  return fetch(base + path, {
    method, headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: body && JSON.stringify(body),
  });
}

test('billing transactions reconcile cents, retries, and guardian read-only access', async () => {
  const [admin, parent, otherParent, foreignAdmin] = await Promise.all([
    account('north-admin', 'admin', 'north'),
    account('north-parent', 'parent', 'north'),
    account('unrelated-parent', 'parent', 'north'),
    account('south-admin', 'admin', 'south'),
  ]);
  // Exercise the production handler concurrently against the same Firestore
  // emulator without timing Functions emulator worker startup.
  const token = await auth.verifyIdToken(admin);
  async function transact(data) {
    try {
      return { result: await handleAdminBilling({ data, auth: { uid: token.uid, token } }, db) };
    } catch (error) {
      if (typeof error?.httpErrorCode?.canonicalName !== 'string') throw error;
      return { error: { status: error.httpErrorCode.canonicalName } };
    }
  }
  await db.doc('students/student-north').set({
    nurseryId: 'north', status: 'active', classroomId: 'oak', guardianUids: ['north-parent'],
  });
  await db.doc('students/student-south').set({
    nurseryId: 'south', status: 'active', classroomId: 'elm', guardianUids: [],
  });
  const create = (data = invoice()) => ({ action: 'create', invoice: data });
  assert.equal((await invoke(null, create())).error.status, 'UNAUTHENTICATED');
  assert.equal((await invoke(parent, create())).error.status, 'PERMISSION_DENIED');
  assert.equal((await invoke(admin, create(invoice('student-south')))).error.status, 'FAILED_PRECONDITION');
  const created = await invoke(admin, create());
  assert.ok(created.result, JSON.stringify(created));
  const { invoiceId } = created.result;
  const ref = db.doc(`fees/${invoiceId}`);
  const ledger = ref.collection('transactions');
  const initial = (await ref.get()).data();
  assert.equal(initial.amountMinor, 9500);
  assert.equal(initial.paidMinor, 0);
  assert.equal(initial.currency, 'LKR');
  assert.equal(initial.classroomId, 'oak');
  assert.equal(initial.createdBy, 'north-admin');
  assert.ok(initial.dueAt instanceof Timestamp);

  const first = payment(invoiceId, 'initial-partial-001', 3000, 'cash-slip-1');
  assert.equal((await invoke(foreignAdmin, first)).error.status, 'NOT_FOUND');
  assert.equal((await invoke(parent, first)).error.status, 'PERMISSION_DENIED');
  for (const amount of [-1, 0, 2.25]) {
    assert.equal((await invoke(admin, { ...first, amountMinor: amount })).error.status, 'INVALID_ARGUMENT');
  }
  assert.equal((await invoke(admin, { ...first, paymentMethod: 'Card' })).error.status, 'INVALID_ARGUMENT');

  const retries = await Promise.all([transact(first), transact(first)]);
  assert.deepEqual(retries, [{ result: { invoiceId, transactionId: first.idempotencyKey } },
    { result: { invoiceId, transactionId: first.idempotencyKey } }]);
  const partial = (await ref.get()).data();
  assert.equal(partial.paidMinor, 3000);
  assert.equal(partial.status, 'partiallyPaid');
  assert.equal((await ledger.get()).size, 1);
  const recorded = (await ledger.doc(first.idempotencyKey).get()).data();
  assert.equal(recorded.recordedBy, 'north-admin');
  assert.equal(recorded.studentId, 'student-north');
  assert.ok(recorded.createdAt instanceof Timestamp);
  assert.equal((await invoke(admin, { ...first, amountMinor: 3001 })).error.status, 'ALREADY_EXISTS');
  assert.equal((await invoke(admin, payment(invoiceId, 'different-key-0001', 100, 'CASH-SLIP-1'))).error.status,
    'ALREADY_EXISTS');
  assert.equal((await invoke(admin, { action: 'update', invoiceId, invoice: invoice() })).error.status,
    'FAILED_PRECONDITION');
  assert.equal((await invoke(admin, {
    action: 'update', invoiceId, invoice: { title: 'Updated description', dueAt: '2027-02-01' },
  })).result.invoiceId, invoiceId);

  const race = await Promise.all([
    transact({ ...payment(invoiceId, 'concurrent-pay-001', 4000, 'bank-1'), paymentMethod: 'Bank Transfer' }),
    transact(payment(invoiceId, 'concurrent-pay-002', 4000, 'cash-2')),
  ]);
  assert.equal(race.filter((entry) => entry.result).length, 1, JSON.stringify(race));
  assert.equal(race.find((entry) => entry.error).error.status, 'FAILED_PRECONDITION');
  assert.equal((await ref.get()).get('paidMinor'), 7000);
  assert.equal((await invoke(admin, payment(invoiceId, 'final-payment-0001', 2500))).result.invoiceId, invoiceId);
  const paid = (await ref.get()).data();
  assert.equal(paid.status, 'paid');
  assert.equal(paid.paidMinor, paid.amountMinor);
  assert.ok(paid.paidAt instanceof Timestamp);
  assert.equal((await ledger.get()).docs.reduce((sum, doc) => sum + doc.get('amountMinor'), 0), paid.paidMinor);

  const second = (await invoke(admin, create())).result.invoiceId;
  const beforeVoid = { ...payment(second, 'void-retained-key1', 1000), paymentMethod: 'Bank Transfer' };
  assert.equal((await invoke(admin, beforeVoid)).result.invoiceId, second);
  assert.equal((await invoke(admin, { action: 'void', invoiceId: second, reason: 'Duplicate charge' })).result.invoiceId,
    second);
  assert.equal((await invoke(admin, beforeVoid)).result.transactionId, beforeVoid.idempotencyKey);
  assert.equal((await invoke(admin, payment(second, 'post-void-pay-001', 50))).error.status, 'FAILED_PRECONDITION');
  const voided = await db.doc(`fees/${second}`).get();
  assert.equal(voided.get('status'), 'voided');
  assert.equal(voided.get('paidMinor'), 1000);
  assert.ok(voided.get('voidedAt') instanceof Timestamp);
  assert.equal((await voided.ref.collection('transactions').get()).size, 1);
  assert.equal((await voided.ref.collection('transactions').doc(beforeVoid.idempotencyKey).get())
    .get('paymentMethod'), 'Bank Transfer');

  await db.doc('fees/legacy-drift').set({
    nurseryId: 'north', studentId: 'student-north', amountMinor: 1000, paidMinor: 200, status: 'partiallyPaid',
  });
  assert.equal((await invoke(admin, payment('legacy-drift', 'legacy-reconcile01', 100))).error.status,
    'FAILED_PRECONDITION');

  const invoicePath = `/fees/${invoiceId}`;
  const receiptPath = `${invoicePath}/transactions/${first.idempotencyKey}`;
  assert.equal((await firestore(invoicePath, parent)).status, 200);
  assert.equal((await firestore(invoicePath, otherParent)).status, 403);
  assert.equal((await firestore(receiptPath, parent)).status, 403);
  assert.equal((await firestore(receiptPath, admin)).status, 200);
  assert.equal((await firestore(receiptPath, foreignAdmin)).status, 403);
  for (const token of [parent, admin]) {
    assert.equal((await firestore(invoicePath, token, 'DELETE')).status, 403);
    assert.equal((await firestore(receiptPath, token, 'DELETE')).status, 403);
  }
  const equals = (fieldPath, stringValue) => ({
    fieldFilter: { field: { fieldPath }, op: 'EQUAL', value: { stringValue } },
  });
  const scoped = await firestore(':runQuery', parent, 'POST', {
    structuredQuery: { from: [{ collectionId: 'fees' }], where: {
      compositeFilter: { op: 'AND', filters: [equals('nurseryId', 'north'), equals('studentId', 'student-north')] },
    } },
  });
  assert.equal(scoped.status, 200, await scoped.text());
  const unscoped = await firestore(':runQuery', parent, 'POST', {
    structuredQuery: { from: [{ collectionId: 'fees' }] },
  });
  assert.equal(unscoped.status, 403);
});
