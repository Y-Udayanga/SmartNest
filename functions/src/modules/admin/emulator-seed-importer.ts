// Explicit CLI-only migration. Never export this from the callable entrypoint.
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { initializeApp, type App } from 'firebase-admin/app';
import { getAuth, type UserRecord } from 'firebase-admin/auth';
import { FieldValue, getFirestore, Timestamp } from 'firebase-admin/firestore';

type Fields = Record<string, unknown>;
const jobs: Record<string, string> = {
  leadTeacher: 'Lead Teacher', nurseryTeacher: 'Nursery Teacher', assistantTeacher: 'Assistant Teacher',
  classroomAssistant: 'Classroom Assistant', nurseryCoordinator: 'Nursery Coordinator', supportStaff: 'Support Staff',
  earlyYearsEducator: 'Early Years Educator', nurseryNurse: 'Nursery Nurse', administrator: 'Administrator', specialNeedsAide: 'Special Needs Aide',
};
const teachingJobs = new Set(['leadTeacher', 'nurseryTeacher', 'assistantTeacher', 'classroomAssistant', 'earlyYearsEducator']);
function fail(message: string): never { throw new Error(message); }
function fields(value: unknown): Fields {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return fail('Expected a fixture object.');
  return value as Fields;
}
function list(value: unknown, max = 100): unknown[] {
  if (!Array.isArray(value) || value.length > max) return fail('Invalid or oversized fixture list.');
  return value;
}
function text(value: unknown, max = 160): string {
  if (typeof value !== 'string' || !value.trim() || value.length > max) return fail('Invalid fixture text.');
  return value.trim();
}
function id(value: unknown): string {
  const result = text(value, 100);
  if (!/^[A-Za-z0-9_-]+$/.test(result) || /^__.*__$/.test(result)) return fail('Use explicit stable alphanumeric fixture IDs.');
  return result;
}
function minor(value: unknown): number {
  if (!Number.isSafeInteger(value) || (value as number) < 0 || (value as number) > 1_000_000_000_000) return fail('Money and capacities must be bounded nonnegative integers.');
  return value as number;
}
function date(value: unknown): Timestamp {
  const source = text(value, 10);
  if (!/^\d{4}-\d{2}-\d{2}$/.test(source)) return fail('Use date-only YYYY-MM-DD fields.');
  const millis = Date.parse(source + 'T00:00:00Z');
  if (!Number.isFinite(millis) || new Date(millis).toISOString().slice(0, 10) !== source || millis < Date.UTC(1900, 0)) return fail('Invalid fixture date.');
  return Timestamp.fromMillis(millis);
}

export function assertEmulatorSeedEnvironment(projectId: string, environment: NodeJS.ProcessEnv = process.env) {
  if (!/^demo-[a-z0-9-]+$/.test(projectId)) return fail('Seed importer requires a demo-* project.');
  for (const key of ['FIRESTORE_EMULATOR_HOST', 'FIREBASE_AUTH_EMULATOR_HOST']) {
    if (!/^(127\.0\.0\.1|localhost):[1-9]\d{0,4}$/.test(environment[key] ?? '')) return fail('Both emulators must use loopback hosts.');
    if (Number(environment[key]!.split(':')[1]) > 65535) return fail('Invalid emulator port.');
  }
  for (const key of ['GCLOUD_PROJECT', 'GOOGLE_CLOUD_PROJECT']) {
    if (environment[key] && environment[key] !== projectId) return fail('Project environment does not match the demo project.');
  }
}

/** All Auth links are explicit existing UIDs. This never creates users or claims. */
export async function importAdminDemo(options: {
  projectId: string; nurseryId: string; adminUid: string; fixture: unknown;
}, app: App) {
  assertEmulatorSeedEnvironment(options.projectId);
  if (app.options.projectId !== options.projectId) return fail('SDK project mismatch.');
  const db = getFirestore(app), auth = getAuth(app);
  const nurseryId = id(options.nurseryId), adminUid = id(options.adminUid);
  const input = fields(options.fixture);
  if (input.version !== 1 || input.fictional !== true) return fail('Only an explicit fictional v1 fixture is supported.');
  const verified = new Map<string, UserRecord>();
  async function account(uid: string, role?: string) {
    let user = verified.get(uid);
    if (!user) { user = await auth.getUser(uid); verified.set(uid, user); }
    if (user.disabled || user.customClaims?.nurseryId !== nurseryId || (role && user.customClaims?.role !== role)) return fail('Auth link is disabled, wrong-role or wrong-nursery.');
    return user;
  }
  await account(adminUid, 'admin');
  const nursery = fields(input.nursery);
  const maps: Record<string, Record<string, string>> = { nursery: {}, classrooms: {}, staff: {}, students: {}, fees: {} };
  const documents = new Map<string, Fields>();
  const audit = { nurseryId, createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp(), createdBy: adminUid, updatedBy: adminUid };
  function mapped(kind: string, source: Fields): string {
    const sourceId = id(source.sourceId), canonicalId = id(source.canonicalId);
    for (const alias of [sourceId, ...list(source.aliases ?? []).map(v => text(v))]) {
      if (Object.hasOwn(maps[kind], alias)) return fail('Duplicate or ambiguous legacy ID/name mapping.');
      Object.defineProperty(maps[kind], alias, { value: canonicalId, enumerable: true });
    }
    return canonicalId;
  }
  function put(path: string, data: Fields) {
    if (documents.has(path)) return fail('Duplicate canonical ID.');
    documents.set(path, { ...audit, ...data });
  }
  maps.nursery[id(nursery.sourceId)] = nurseryId;
  put('nurseries/' + nurseryId, { name: text(nursery.name), locale: 'en_LK', contact: {}, studentEnrollmentRevision: 0 });
  const members = list(input.staff).map(fields), rooms = list(input.classrooms).map(fields);
  const students = list(input.students).map(fields), fees = list(input.fees ?? []).map(fields);
  for (const source of members) mapped('staff', source);
  for (const source of rooms) mapped('classrooms', source);
  for (const source of students) mapped('students', source);
  for (const source of fees) mapped('fees', source);
  function reference(kind: string, value: unknown): string {
    const key = text(value);
    if (!Object.hasOwn(maps[kind], key)) return fail('Unmapped legacy reference. Names must have an explicit unambiguous alias.');
    const found = maps[kind][key];
    return found;
  }
  const authLinks = new Set<string>();
  for (const source of members) {
    const staffId = reference('staff', source.sourceId), uid = id(source.authUid);
    if (authLinks.has(uid)) return fail('Duplicate staff Auth link.');
    authLinks.add(uid);
    const user = await account(uid);
    const jobRole = text(source.jobRole);
    if (!Object.hasOwn(jobs, jobRole)) return fail('Invalid employment role.');
    const status = source.status ?? 'active';
    if (!['active', 'onLeave', 'inactive'].includes(status as string)) return fail('Invalid staff status.');
    const assignments = rooms.filter(room => list(room.staffIds ?? []).some(v => reference('staff', v) === staffId));
    if (assignments.length && (status !== 'active' || user.customClaims?.role !== 'teacher' || !teachingJobs.has(jobRole))) return fail('Only active verified teaching staff can be assigned.');
    put('staff/' + staffId, { authUid: uid, fullName: text(source.fullName), jobRole, jobTitle: jobs[jobRole], status,
      staffDisplayId: source.sourceId, joiningDate: date(source.joiningDate), email: user.email ?? '',
      assignedClassroomIds: assignments.map(room => reference('classrooms', room.sourceId)) });
    put('staffAuthLinks/' + uid, { staffId });
  }
  for (const source of rooms) {
    const classroomId = reference('classrooms', source.sourceId), capacity = minor(source.capacity);
    if (!capacity || capacity >= 2147483647) return fail('Classroom capacity must be positive and within the classroom contract.');
    const staffIds = list(source.staffIds ?? []).map(v => reference('staff', v));
    if (new Set(staffIds).size !== staffIds.length) return fail('Duplicate classroom staff references.');
    const lead = source.leadStaffId == null ? null : reference('staff', source.leadStaffId);
    if (lead && !staffIds.includes(lead)) return fail('Lead teacher must be assigned to the classroom.');
    put('classrooms/' + classroomId, { name: text(source.name), roomNumber: text(source.roomNumber), ageGroup: text(source.ageGroup), capacity,
      status: 'active', staffUids: staffIds.map(key => documents.get('staff/' + key)!.authUid),
      leadTeacherUid: lead ? documents.get('staff/' + lead)!.authUid : '' });
  }
  const enrollmentReferences = new Set<string>();
  for (const source of students) {
    const studentId = reference('students', source.sourceId), classroomId = reference('classrooms', source.classroomId);
    const guardianUids = list(source.guardianUids, 10).map(id);
    if (!guardianUids.length || new Set(guardianUids).size !== guardianUids.length) return fail('Every student needs unique guardian UIDs.');
    for (const uid of guardianUids) await account(uid, 'parent');
    const status = source.status ?? 'active';
    if (!['active', 'inactive', 'pending', 'archived'].includes(status as string)) return fail('Invalid enrollment state.');
    const displayId = source.enrollmentReference == null ? id(source.sourceId) : text(source.enrollmentReference, 64);
    const key = displayId.toLowerCase();
    if (enrollmentReferences.has(key)) return fail('Duplicate enrollment reference.');
    enrollmentReferences.add(key);
    const birth = date(source.dateOfBirth), enrolled = date(source.enrollmentDate);
    if (birth.toMillis() > enrolled.toMillis() || birth.toMillis() > Date.now()) return fail('Invalid student birth date.');
    put('students/' + studentId, { classroomId, guardianUids, status, enrollmentReference: key,
      profile: { studentDisplayId: displayId, fullName: text(source.fullName), dateOfBirth: birth, enrollmentDate: enrolled } });
  }
  for (const [path, room] of documents) {
    if (!path.startsWith('classrooms/')) continue;
    const classroomId = path.split('/')[1];
    const occupied = [...documents].filter(([p, student]) => p.startsWith('students/') && student.status === 'active' && student.classroomId === classroomId).length;
    if (occupied > (room.capacity as number)) return fail('Seed exceeds classroom capacity.');
  }
  for (const source of fees) {
    const invoiceId = reference('fees', source.sourceId), studentId = reference('students', source.studentId);
    const amountMinor = minor(source.amountMinor), transactions = list(source.transactions ?? []).map(fields);
    if (!amountMinor) return fail('Invoice amount must be positive.');
    let paidMinor = 0;
    for (const payment of transactions) {
      const amount = minor(payment.amountMinor);
      paidMinor = minor(paidMinor + amount);
      if (!amount || paidMinor > amountMinor || !['Cash', 'Bank Transfer'].includes(payment.paymentMethod as string)) return fail('Invalid payment entry or overpayment.');
      put(`fees/${invoiceId}/transactions/${id(payment.sourceId)}`, { invoiceId, studentId, amountMinor: amount, currency: 'LKR',
        paymentMethod: payment.paymentMethod, paymentAt: date(payment.paymentAt), recordedBy: adminUid, referenceNumber: '', note: 'Fictional imported opening payment' });
    }
    put('fees/' + invoiceId, { studentId, classroomId: documents.get('students/' + studentId)!.classroomId,
      amountMinor, paidMinor, currency: 'LKR', status: source.voided === true ? 'voided' : paidMinor === amountMinor ? 'paid' : paidMinor ? 'partiallyPaid' : 'pending',
      invoiceNumber: source.sourceId, title: 'Imported demo nursery fee', feeType: 'tuition', billingPeriod: text(source.billingMonth),
      billingMonth: date(source.billingMonth), dueAt: date(source.dueAt), discountMinor: 0,
      lineItems: [{ title: 'Demo opening charge', amountMinor }], ...(source.voided === true ? { voidReason: 'Voided legacy demo invoice' } : {}) });
  }
  if (documents.size > 400) return fail('Fixture exceeds the atomic migration size limit.');
  const digest = createHash('sha256').update(JSON.stringify(input)).digest('hex');
  const marker = db.doc(`nurseries/${nurseryId}/adminMigrations/demo-v1`);
  return db.runTransaction(async tx => {
    const previous = await tx.get(marker);
    if (previous.exists) {
      if (previous.get('digest') !== digest) return fail('A different seed was already imported. No data was overwritten.');
      return { imported: false, maps: previous.get('maps') as typeof maps };
    }
    const targets = await tx.getAll(...[...documents.keys()].map(path => db.doc(path)));
    if (targets.some(doc => doc.exists)) return fail('Target data already exists. Import requires an empty destination.');
    for (const collection of ['students', 'staff', 'classrooms', 'fees', 'events']) {
      if (!(await tx.get(db.collection(collection).where('nurseryId', '==', nurseryId).limit(1))).empty) {
        return fail('Nursery already contains data. Import requires an empty destination.');
      }
    }
    // Global UID uniqueness is deliberately bounded and independent of tenant
    // naming, matching the trusted staff-link reservation contract.
    for (const uid of authLinks) {
      if (!(await tx.get(db.collection('staff').where('authUid', '==', uid).limit(1))).empty) {
        return fail('Auth UID is already linked to an employment record.');
      }
    }
    for (const [path, data] of documents) tx.create(db.doc(path), data);
    tx.create(marker, { ...audit, version: 1, digest, maps });
    return { imported: true, maps };
  });
}

async function main() {
  const args = process.argv.slice(2);
  if (args.length !== 4) return fail('Usage: node emulator-seed-importer.js demo-project nurseryId verifiedAdminUid fixture.json');
  const [projectId, nurseryId, adminUid, path] = args;
  assertEmulatorSeedEnvironment(projectId); // Before reading input or initializing any SDK.
  const fixture: unknown = JSON.parse(await readFile(path, 'utf8'));
  const app = initializeApp({ projectId });
  const result = await importAdminDemo({ projectId, nurseryId, adminUid, fixture }, app);
  process.stdout.write(JSON.stringify({ imported: result.imported, maps: result.maps }) + '\n');
}
if (require.main === module) main().catch(error => { process.stderr.write(String(error) + '\n'); process.exitCode = 1; });
