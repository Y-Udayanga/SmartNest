import assert from 'node:assert/strict';
import { after, test } from 'node:test';
import { createRequire } from 'node:module';
import { readFile } from 'node:fs/promises';
import { resolve, dirname } from 'node:path';
import { createServer } from 'node:http';
import { spawn } from 'node:child_process';
import { initializeApp, deleteApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

const projectId = 'demo-smartnest-handoff', nurseryId = 'nursery-north';
const require = createRequire(import.meta.url);
const compiled = process.env.SMARTNEST_ADMIN_MODULE_DIR ?? 'functions/lib/modules/admin';
const load = name => require(resolve(compiled, name + '.js'));
const { assertEmulatorSeedEnvironment, importAdminDemo } = load('emulator-seed-importer');
assertEmulatorSeedEnvironment(projectId);
const app = initializeApp({ projectId }), auth = getAuth(app), db = getFirestore(app);
const fixture = JSON.parse(await readFile(new URL('./legacy-demo.fixture.json', import.meta.url), 'utf8'));
const handlers = {
  adminStudentEnrollment: request => load('student-enrollment').handleAdminStudentEnrollment(request, db, auth),
  adminStaffEmployment: request => load('staff-employment').handleAdminStaffEmployment(request, db, auth),
  adminClassroomManagement: request => load('classroom-management').handleAdminClassroomManagement(request, db, auth),
  adminBilling: request => load('billing-ledger').handleAdminBilling(request, db),
  adminNurseryEvents: request => load('nursery-events').handleAdminNurseryEvents(request, db),
  adminReporting: request => load('admin-reporting').handleAdminReporting(request, db),
};
let server;
after(async () => { if (server) await new Promise(resolve => server.close(resolve)); await db.terminate(); await deleteApp(app); });
async function user(uid, role, tenant = nurseryId) {
  await auth.createUser({ uid, email: `${uid}@example.test`, password: 'EmulatorOnly123!' });
  await auth.setCustomUserClaims(uid, { role, nurseryId: tenant });
  const response = await fetch(`http://${process.env.FIREBASE_AUTH_EMULATOR_HOST}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=fake`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email: `${uid}@example.test`, password: 'EmulatorOnly123!', returnSecureToken: true }),
  });
  assert.equal(response.status, 200);
  const { idToken } = await response.json(), token = await auth.verifyIdToken(idToken);
  return { uid, token, idToken };
}

test('one-time migration and all admin module handoff contracts', { timeout: 300000 }, async t => {
  const admin = await user('demo-admin-north', 'admin');
  const parent = await user('demo-parent-north', 'parent');
  await user('demo-teacher-north', 'teacher');
  const foreign = await user('demo-admin-south', 'admin', 'nursery-south');
  const options = { projectId, nurseryId, adminUid: admin.uid, fixture };
  await t.test('production, remote hosts, wrong project and unverified identities fail closed', async () => {
    assert.throws(() => assertEmulatorSeedEnvironment('production-project'), /demo-/);
    assert.throws(() => assertEmulatorSeedEnvironment(projectId, { FIRESTORE_EMULATOR_HOST: 'remote.example:8080', FIREBASE_AUTH_EMULATOR_HOST: '127.0.0.1:9099' }), /loopback/);
    assert.throws(() => assertEmulatorSeedEnvironment(projectId, { FIRESTORE_EMULATOR_HOST: '127.0.0.1:8080', FIREBASE_AUTH_EMULATOR_HOST: '127.0.0.1:9099', GCLOUD_PROJECT: 'another-project' }), /match/);
    await assert.rejects(importAdminDemo({ ...options, adminUid: parent.uid }, app), /wrong-role/);
    await assert.rejects(importAdminDemo({ ...options, adminUid: foreign.uid }, app), /wrong-nursery/);
    const duplicate = structuredClone(fixture);
    duplicate.staff.push({ ...duplicate.staff[0], sourceId: 'staff_2', canonicalId: 'another-staff', aliases: [] });
    await assert.rejects(importAdminDemo({ ...options, fixture: duplicate }, app), /Duplicate staff Auth link/);
    const full = structuredClone(fixture); full.classrooms[0].capacity = 0;
    await assert.rejects(importAdminDemo({ ...options, fixture: full }, app), /capacity/);
    assert.equal((await db.doc(`nurseries/${nurseryId}`).get()).exists, false);
  });
  await t.test('concurrent import runs once, preserves ID/name links and reconciles ledger', async () => {
    const results = await Promise.all([importAdminDemo(options, app), importAdminDemo(options, app)]);
    assert.equal(results.filter(r => r.imported).length, 1);
    assert.equal(results[0].maps.students.child_1, 'demo-student-amaya');
    assert.equal(results[0].maps.classrooms['Little Explorers'], 'demo-room-explorers');
    const student = (await db.doc('students/demo-student-amaya').get()).data();
    assert.deepEqual(student.guardianUids, ['demo-parent-north']);
    assert.equal(student.classroomId, 'demo-room-explorers');
    assert.equal((await db.doc('staffAuthLinks/demo-teacher-north').get()).get('staffId'), 'demo-staff-nethmi');
    const invoice = (await db.doc('fees/demo-invoice-amaya').get()).data();
    const ledger = await db.collection('fees/demo-invoice-amaya/transactions').get();
    assert.equal(invoice.paidMinor, ledger.docs.reduce((total, doc) => total + doc.get('amountMinor'), 0));
    const changed = structuredClone(fixture); changed.nursery.name = 'Changed fixture';
    await assert.rejects(importAdminDemo({ ...options, fixture: changed }, app), /already imported/);
  });
  await t.test('scoped rules allow adapter reads and deny unfiltered, parent ledger and client writes', async () => {
    const root = `http://${process.env.FIRESTORE_EMULATOR_HOST}/v1/projects/${projectId}/databases/(default)/documents`;
    const request = (token, path, options = {}) => fetch(root + path, { ...options, headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token } });
    assert.equal((await request(admin.idToken, '/students/demo-student-amaya')).status, 200);
    assert.equal((await request(parent.idToken, '/fees/demo-invoice-amaya')).status, 200);
    assert.equal((await request(foreign.idToken, '/students/demo-student-amaya')).status, 403);
    assert.equal((await request(parent.idToken, '/fees/demo-invoice-amaya/transactions/legacy-payment-0001')).status, 403);
    assert.equal((await request(admin.idToken, '/students?pageSize=100')).status, 403);
    assert.equal((await request(admin.idToken, '/students/demo-student-amaya', { method: 'PATCH', body: JSON.stringify({ fields: { nurseryId: { stringValue: 'nursery-south' } } }) })).status, 403);
  });
  // Test-only loopback RPC harness: verifies Auth-emulator tokens and dispatches
  // unchanged production handlers. It is not a deployable callable or seed API.
  server = createServer(async (req, res) => {
    try {
      const key = req.url?.slice(1), handle = handlers[key];
      if (req.method !== 'POST' || !handle) { res.writeHead(404); res.end(); return; }
      const token = await auth.verifyIdToken((req.headers.authorization ?? '').replace(/^Bearer /, ''));
      let raw = ''; for await (const chunk of req) { raw += chunk; if (raw.length > 100000) throw new Error('Oversized request'); }
      const result = await handle({ auth: { uid: token.uid, token }, data: JSON.parse(raw).data });
      res.setHeader('Content-Type', 'application/json'); res.end(JSON.stringify({ result }));
    } catch (error) { res.writeHead(400, { 'Content-Type': 'application/json' }); res.end(JSON.stringify({ error: { code: error.code, message: error.message } })); }
  });
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  if (process.env.SMARTNEST_RUN_FLUTTER_UI === 'true') await t.test('Flutter screens use emulator records and authenticated production handlers', { timeout: 180000 }, async () => {
    const workspace = process.env.SMARTNEST_WORKSPACE;
    assert.ok(workspace, 'Set SMARTNEST_WORKSPACE to the repository root.');
    const code = await new Promise((finish, reject) => {
      const child = spawn(process.env.SMARTNEST_FLUTTER ?? 'C:/flutter/bin/flutter.bat', [
        'test', 'test/backend/admin/admin_handoff_widget_emulator_test.dart', '--dart-define=SMARTNEST_ADMIN_EMULATOR_TEST=true',
      ], { cwd: workspace, shell: process.platform === 'win32', stdio: 'inherit', env: {
        ...process.env, SMARTNEST_ADMIN_TEST_RPC_URL: `http://127.0.0.1:${server.address().port}`,
        SMARTNEST_TEST_FONT_PATH: process.env.SMARTNEST_TEST_FONT_PATH ?? resolve(dirname(process.env.SMARTNEST_FLUTTER ?? 'C:/flutter/bin/flutter.bat'), 'cache/artifacts/material_fonts/roboto-regular.ttf'),
      } });
      child.on('error', reject); child.on('exit', finish);
    });
    assert.equal(code, 0, 'Flutter emulator-backed UI checks failed.');
  });
  await t.test('canonical lifecycle operations remain usable after migration', async () => {
    const call = (name, data, principal = admin) => handlers[name]({ auth: principal, data });
    await assert.rejects(call('adminStudentEnrollment', { action: 'archive', studentId: 'demo-student-amaya' }, parent), e => e.code === 'permission-denied');
    const created = await call('adminClassroomManagement', { action: 'create', classroom: { name: 'Transfer Room', roomNumber: 'T1', ageGroup: '3 - 4 Years', capacity: 2, status: 'active' } });
    await call('adminStudentEnrollment', { action: 'setClassroom', studentId: 'demo-student-amaya', classroomId: created.classroomId });
    assert.equal((await db.doc('students/demo-student-amaya').get()).get('classroomId'), created.classroomId);
    await call('adminStaffEmployment', { action: 'setStatus', staffId: 'demo-staff-nethmi', status: 'inactive' });
    assert.deepEqual((await db.doc('staff/demo-staff-nethmi').get()).get('assignedClassroomIds'), []);
    await call('adminClassroomManagement', { action: 'setStatus', classroomId: 'demo-room-explorers', status: 'archived' });
    await call('adminBilling', { action: 'void', invoiceId: 'demo-invoice-amaya', reason: 'Fictional migration verification' });
    const beforeArchive = await db.collection('fees/demo-invoice-amaya/transactions').get();
    await call('adminStudentEnrollment', { action: 'archive', studentId: 'demo-student-amaya' });
    assert.equal((await db.doc('students/demo-student-amaya').get()).get('status'), 'archived');
    assert.equal((await db.collection('fees/demo-invoice-amaya/transactions').get()).size, beforeArchive.size);
  });
});
