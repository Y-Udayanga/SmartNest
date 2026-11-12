import { FieldPath, getFirestore, Timestamp, type Firestore, type Query, type QueryDocumentSnapshot } from 'firebase-admin/firestore';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';

type Request = Pick<CallableRequest<unknown>, 'auth' | 'data'>;
type Row = Record<string, unknown>;
const kinds = ['students', 'staff', 'classrooms', 'invoices', 'transactions'] as const;
type Kind = typeof kinds[number];
const pageSize = 100;
const readBudget = 10000;

function invalid(message: string): never { throw new HttpsError('invalid-argument', message); }
function corrupt(message: string): never { throw new HttpsError('failed-precondition', message); }
function object(value: unknown): Row {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return invalid('Invalid report request.');
  return value as Row;
}
function identifier(value: unknown): value is string {
  return typeof value === 'string' && /^[^/]{1,128}$/.test(value) && value !== '.' && value !== '..';
}
// Date-only billing/enrollment fields use UTC midnight; payment dates use instants.
function date(value: unknown): number {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return invalid('Use YYYY-MM-DD dates.');
  const result = Date.parse(value + 'T00:00:00Z');
  if (!Number.isFinite(result) || new Date(result).toISOString().slice(0, 10) !== value || result < Date.UTC(2000, 0)) {
    return invalid('Invalid reporting date.');
  }
  return result;
}
function money(value: unknown): number {
  if (!Number.isSafeInteger(value) || (value as number) < 0) return corrupt('Invalid integer monetary value.');
  return value as number;
}
function add(a: number, b: number): number { return money(a + b); }
function countBy(rows: Row[], field: string): Record<string, number> {
  const result = new Map<string, number>();
  for (const row of rows) {
    const key = typeof row[field] === 'string' ? row[field] as string : 'unknown';
    result.set(key, (result.get(key) ?? 0) + 1);
  }
  return Object.fromEntries(result);
}

export async function handleAdminReporting(request: Request, db: Firestore) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to view reports.');
  const { role, nurseryId } = request.auth.token;
  if (role !== 'admin' || !identifier(nurseryId)) throw new HttpsError('permission-denied', 'A nursery admin account is required.');
  const input = object(request.data);
  if (Object.keys(input).some(key => !['action', 'start', 'end', 'kind', 'cursor', 'pageSize'].includes(key))) {
    return invalid('Unexpected report fields. Tenant scope comes from verified claims.');
  }
  const start = date(input.start), end = date(input.end) + 86400000;
  if (end <= start || end - start > 366 * 86400000) return invalid('Select a reporting period of at most 366 days.');
  const firstMonth = Date.UTC(new Date(start).getUTCFullYear(), new Date(start).getUTCMonth());
  const last = new Date(end - 1);
  const nextMonth = Date.UTC(last.getUTCFullYear(), last.getUTCMonth() + 1);
  const paymentStart = start - 330 * 60000, paymentEnd = end - 330 * 60000;
  function query(kind: Kind): Query {
    const q = kind === 'transactions' ? db.collectionGroup('transactions') : db.collection(kind === 'invoices' ? 'fees' : kind);
    let scoped: Query = q.where('nurseryId', '==', nurseryId);
    if (kind === 'invoices') scoped = scoped.where('billingMonth', '>=', Timestamp.fromMillis(firstMonth))
      .where('billingMonth', '<', Timestamp.fromMillis(nextMonth)).orderBy('billingMonth');
    if (kind === 'transactions') scoped = scoped.where('paymentAt', '>=', Timestamp.fromMillis(paymentStart))
      .where('paymentAt', '<', Timestamp.fromMillis(paymentEnd)).orderBy('paymentAt');
    return scoped.orderBy(FieldPath.documentId());
  }
  const generatedAt = new Date().toISOString();
  return db.runTransaction(async tx => {
    let reads = 0;
    const charge = (n: number) => {
      reads += n;
      if (reads > readBudget) throw new HttpsError('resource-exhausted', 'Report exceeds 10000 records. Narrow the period or request a coordinator-approved reporting strategy.');
    };
    async function scan(q: Query): Promise<QueryDocumentSnapshot[]> {
      const rows: QueryDocumentSnapshot[] = [];
      let after: QueryDocumentSnapshot | undefined;
      while (true) {
        const page = await tx.get((after ? q.startAfter(after) : q).limit(pageSize));
        charge(page.size);
        rows.push(...page.docs);
        if (page.size < pageSize) return rows;
        after = page.docs[page.docs.length - 1];
      }
    }
    function row(doc: QueryDocumentSnapshot, kind: Kind): Row {
      const d = doc.data();
      if (d.nurseryId !== nurseryId) return corrupt('Invalid report tenant.');
      if (kind === 'transactions' && !/^fees\/[^/]+\/transactions\/[^/]+$/.test(doc.ref.path)) {
        return corrupt('An unrelated transactions collection conflicts with the billing query.');
      }
      // Deliberately omit guardian/contact data and private notes from drilldowns.
      return { id: doc.id, path: doc.ref.path, status: d.status ?? null,
        ...(kind === 'students' ? { classroomId: d.classroomId ?? '', enrollmentDate: d.profile?.enrollmentDate instanceof Timestamp ? d.profile.enrollmentDate.toDate().toISOString() : null } : {}),
        ...(kind === 'staff' ? { jobTitle: d.jobTitle ?? 'Unknown', assignedClassroomIds: d.assignedClassroomIds ?? [] } : {}),
        ...(kind === 'classrooms' ? { capacity: d.capacity } : {}),
        ...(kind === 'invoices' ? { studentId: d.studentId, amountMinor: money(d.amountMinor), paidMinor: money(d.paidMinor), currency: d.currency } : {}),
        ...(kind === 'transactions' ? { invoiceId: d.invoiceId, amountMinor: money(d.amountMinor), paymentAt: d.paymentAt.toDate().toISOString(), currency: d.currency } : {}),
      };
    }
    if (input.action === 'page') {
      if (!kinds.includes(input.kind as Kind)) return invalid('Invalid report collection.');
      const kind = input.kind as Kind;
      const size = input.pageSize ?? 25;
      if (!Number.isInteger(size) || (size as number) < 1 || (size as number) > 100) return invalid('Page size must be 1–100.');
      let q = query(kind);
      if (input.cursor != null) {
        const c = object(input.cursor);
        if (Object.keys(c).some(k => !['path', 'at'].includes(k)) || typeof c.path !== 'string' || c.path.length > 500) return invalid('Invalid report cursor.');
        const root = kind === 'invoices' ? 'fees' : kind;
        const validPath = kind === 'transactions' ? /^fees\/[^/]+\/transactions\/[^/]+$/.test(c.path) : c.path.split('/').length === 2 && c.path.startsWith(root + '/');
        if (!validPath) return invalid('Invalid cursor path.');
        if (kind === 'invoices' || kind === 'transactions') {
          if (typeof c.at !== 'string' || !Number.isFinite(Date.parse(c.at))) return invalid('Invalid cursor date.');
          q = q.startAfter(Timestamp.fromMillis(Date.parse(c.at)), db.doc(c.path));
        } else q = q.startAfter(db.doc(c.path));
      }
      const snapshot = await tx.get(q.limit((size as number) + 1));
      const docs = snapshot.docs.slice(0, size as number);
      const lastDoc = docs.at(-1);
      const at = lastDoc?.get(kind === 'invoices' ? 'billingMonth' : 'paymentAt');
      return { generatedAt, nurseryId, rows: docs.map(d => row(d, kind)),
        nextCursor: snapshot.size > (size as number) && lastDoc ? { path: lastDoc.ref.path,
          ...((kind === 'invoices' || kind === 'transactions') ? { at: at.toDate().toISOString() } : {}) } : null };
    }
    if (input.action !== 'summary') return invalid('Invalid report action.');
    const students = (await scan(query('students'))).map(d => row(d, 'students'));
    const staff = (await scan(query('staff'))).map(d => row(d, 'staff'));
    const classrooms = (await scan(query('classrooms'))).map(d => row(d, 'classrooms'));
    const invoices = await scan(query('invoices'));
    const receipts = await scan(query('transactions'));
    const invoiceCache = new Map(invoices.map(doc => [doc.id, doc.data()]));
    let billedMinor = 0, paidMinor = 0, outstandingMinor = 0, overdueMinor = 0, voidedCount = 0;
    for (const invoice of invoices) {
      const d = invoice.data();
      if (d.currency !== 'LKR') return corrupt('Reports require LKR invoices.');
      const amount = money(d.amountMinor), paid = money(d.paidMinor);
      if (paid > amount) return corrupt('Invoice is overpaid.');
      const ledger = await scan(invoice.ref.collection('transactions').orderBy(FieldPath.documentId()));
      let reconciled = 0;
      for (const entry of ledger) {
        const payment = entry.data();
        if (payment.nurseryId !== nurseryId || payment.invoiceId !== invoice.id || payment.currency !== 'LKR' || payment.studentId !== d.studentId) return corrupt('Ledger scope does not match its invoice.');
        reconciled = add(reconciled, money(payment.amountMinor));
      }
      if (reconciled !== paid) return corrupt('Invoice payments do not reconcile with the ledger.');
      if (d.status === 'voided') { voidedCount++; continue; }
      billedMinor = add(billedMinor, amount); paidMinor = add(paidMinor, paid);
      outstandingMinor = add(outstandingMinor, amount - paid);
      if (!(d.dueAt instanceof Timestamp)) return corrupt('Invoice due date is missing.');
      if (d.dueAt.toMillis() < Date.parse(generatedAt)) overdueMinor = add(overdueMinor, amount - paid);
    }
    let receiptsMinor = 0, retainedVoidedMinor = 0;
    for (const receipt of receipts) {
      row(receipt, 'transactions');
      const d = receipt.data(), invoiceId = receipt.ref.parent.parent!.id;
      let invoice = invoiceCache.get(invoiceId);
      if (!invoice) { const snapshot = await tx.get(db.doc('fees/' + invoiceId)); charge(1); invoice = snapshot.data(); if (invoice) invoiceCache.set(invoiceId, invoice); }
      if (!invoice || invoice.nurseryId !== nurseryId || invoice.studentId !== d.studentId || d.invoiceId !== invoiceId || d.currency !== 'LKR') return corrupt('Receipt has no matching nursery invoice.');
      if (invoice.status === 'voided') retainedVoidedMinor = add(retainedVoidedMinor, money(d.amountMinor));
      else receiptsMinor = add(receiptsMinor, money(d.amountMinor));
    }
    const activeStudents = students.filter(s => s.status === 'active');
    const activeRooms = classrooms.filter(c => c.status === 'active');
    let capacity = 0, occupied = 0, available = 0;
    for (const room of activeRooms) {
      capacity = add(capacity, money(room.capacity));
      const enrolled = activeStudents.filter(s => s.classroomId === room.id).length;
      occupied += enrolled;
      available += Math.max(0, (room.capacity as number) - enrolled);
    }
    return { generatedAt, nurseryId, start: input.start, end: input.end, timezone: 'Asia/Colombo', currency: 'LKR',
      enrollment: { total: students.length, byStatus: countBy(students, 'status'), newInPeriod: students.filter(s => typeof s.enrollmentDate === 'string' && Date.parse(s.enrollmentDate) >= start && Date.parse(s.enrollmentDate) < end).length },
      staff: { total: staff.length, byStatus: countBy(staff, 'status'), activeByJobTitle: countBy(staff.filter(s => s.status === 'active'), 'jobTitle') },
      classrooms: { total: classrooms.length, active: activeRooms.length, capacity, occupied, available,
        overCapacity: activeRooms.filter(c => activeStudents.filter(s => s.classroomId === c.id).length > (c.capacity as number)).length,
        activeStudentsOutsideActiveRooms: activeStudents.filter(s => !activeRooms.some(c => c.id === s.classroomId)).length },
      invoices: { count: invoices.length, voidedCount, billedMinor, paidMinor, outstandingMinor, overdueMinor, receiptsMinor, retainedVoidedMinor },
      observations: { availability: 'unavailable', explanation: 'The shared observation contract has no agreed reporting date or completeness measure. Missing evidence is not zero development or attendance.' },
    };
  }, { readOnly: true });
}

export const adminReporting = onCall({ enforceAppCheck: true, timeoutSeconds: 120 }, request => handleAdminReporting(request, getFirestore()));
