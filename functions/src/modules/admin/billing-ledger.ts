import { FieldValue, getFirestore, Timestamp, type Firestore } from 'firebase-admin/firestore';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';

type Fields = Record<string, unknown>;
const maxMinor = 1_000_000_000_000;
const feeTypes = new Set(['tuition', 'meals', 'activity', 'transport', 'enrollment', 'uniformsAndSupplies']);
const methods = new Set(['Cash', 'Bank Transfer']);

function invalid(message: string): never {
  throw new HttpsError('invalid-argument', message);
}

function fields(value: unknown, allowed: string[]): Fields {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return invalid('Invalid billing request.');
  const data = value as Fields;
  if (Object.keys(data).some((key) => !allowed.includes(key))) return invalid('Unexpected billing fields.');
  return data;
}

function validId(value: unknown): value is string {
  return typeof value === 'string' && value.length > 0 && value.length <= 128 &&
    value.trim() === value && !value.includes('/') && value !== '.' && value !== '..' &&
    !/^__.*__$/.test(value);
}

function id(value: unknown): string {
  if (!validId(value)) return invalid('Invalid invoice or student ID.');
  return value;
}

function text(value: unknown, label: string, max: number, required = false): string {
  if (value == null && !required) return '';
  if (typeof value !== 'string' || value.trim().length > max || (required && !value.trim())) {
    return invalid(`Invalid ${label}.`);
  }
  return value.trim();
}

function isMinor(value: unknown, minimum = 0): value is number {
  return typeof value === 'number' && Number.isSafeInteger(value) && value >= minimum && value <= maxMinor;
}

function money(value: unknown, minimum = 0): number {
  if (!isMinor(value, minimum)) return invalid('Enter a valid amount in LKR minor units.');
  return value;
}

function date(value: unknown, label: string): Timestamp {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value)) return invalid(`Invalid ${label}.`);
  const parsed = new Date(`${value}T00:00:00Z`);
  if (!Number.isFinite(parsed.valueOf()) || parsed.toISOString().slice(0, 10) !== value ||
      parsed.getUTCFullYear() < 2000) return invalid(`Invalid ${label}.`);
  return Timestamp.fromDate(parsed);
}

function invoiceInput(value: unknown) {
  const data = fields(value, ['title', 'notes', 'dueAt', 'charges']);
  const metadata = {
    title: text(data.title, 'invoice description', 200, true),
    notes: text(data.notes, 'invoice notes', 2000),
    dueAt: date(data.dueAt, 'due date'),
  };
  if (data.charges === undefined) return { metadata };
  const charges = fields(data.charges, ['studentId', 'feeType', 'billingPeriod', 'billingMonth', 'lineItems', 'discountMinor']);
  if (typeof charges.feeType !== 'string' || !feeTypes.has(charges.feeType)) return invalid('Invalid fee type.');
  if (!Array.isArray(charges.lineItems) || charges.lineItems.length < 1 || charges.lineItems.length > 30) {
    return invalid('Provide between one and 30 line items.');
  }
  const lineItems = charges.lineItems.map((entry) => {
    const item = fields(entry, ['title', 'amountMinor']);
    return { title: text(item.title, 'line description', 200, true), amountMinor: money(item.amountMinor, 1) };
  });
  const discountMinor = money(charges.discountMinor);
  const amountMinor = money(lineItems.reduce((sum, item) => sum + item.amountMinor, 0) - discountMinor, 1);
  return {
    metadata,
    charges: {
      studentId: id(charges.studentId), feeType: charges.feeType,
      billingPeriod: text(charges.billingPeriod, 'billing period', 100, true),
      billingMonth: date(charges.billingMonth, 'billing month'), lineItems, discountMinor, amountMinor,
    },
  };
}

function paymentInput(data: Fields) {
  const key = data.idempotencyKey;
  if (typeof key !== 'string' || !/^[A-Za-z0-9_-]{16,128}$/.test(key) || /^__.*__$/.test(key)) {
    return invalid('Invalid payment retry key.');
  }
  const method = data.paymentMethod;
  if (typeof method !== 'string' || !methods.has(method)) return invalid('Select cash or bank transfer.');
  const paymentAt = date(data.paymentAt, 'payment date');
  if (paymentAt.toMillis() > Date.now() + 330 * 60_000) return invalid('Payment date cannot be in the future.');
  return {
    key, paymentAt, paymentMethod: method, amountMinor: money(data.amountMinor, 1),
    referenceNumber: text(data.referenceNumber, 'reference number', 150),
    note: text(data.note, 'payment note', 1000),
  };
}

export async function handleAdminBilling(
  request: Pick<CallableRequest<unknown>, 'auth' | 'data'>, db: Firestore,
) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in to manage invoices.');
  const { uid, token } = request.auth;
  const nurseryId = token.nurseryId;
  if (token.role !== 'admin' || !validId(nurseryId)) {
    throw new HttpsError('permission-denied', 'Only nursery administrators can manage invoices.');
  }

  const action = (request.data as Fields | undefined)?.action;
  if (action !== 'create' && action !== 'update' && action !== 'pay' && action !== 'void') {
    return invalid('Unknown billing action.');
  }
  const data = fields(request.data, [
    'action', ...(action === 'create' ? [] : ['invoiceId']),
    ...(action === 'create' || action === 'update' ? ['invoice'] : action === 'void' ? ['reason'] :
      ['idempotencyKey', 'amountMinor', 'paymentMethod', 'paymentAt', 'referenceNumber', 'note']),
  ]);
  const input = action === 'create' || action === 'update' ? invoiceInput(data.invoice) : undefined;
  const payment = action === 'pay' ? paymentInput(data) : undefined;
  const reason = action === 'void' ? text(data.reason, 'void reason', 1000, true) : undefined;
  const invoices = db.collection('fees');
  const invoice = action === 'create' ? invoices.doc() : invoices.doc(id(data.invoiceId));

  return db.runTransaction(async (tx) => {
    const current = action === 'create' ? undefined : (await tx.get(invoice)).data();
    if (action !== 'create' && current?.nurseryId !== nurseryId) {
      throw new HttpsError('not-found', 'Invoice was not found in this nursery.');
    }
    const audit = { updatedAt: FieldValue.serverTimestamp(), updatedBy: uid };
    const voided = current?.status === 'voided' || current?.status === 'void';

    if (payment) {
      const ledger = invoice.collection('transactions');
      const { key, ...entry } = payment;
      const transaction = ledger.doc(key);
      const existing = (await tx.get(transaction)).data();
      if (existing) {
        if (existing.amountMinor === entry.amountMinor && existing.paymentMethod === entry.paymentMethod &&
            existing.paymentAt instanceof Timestamp && existing.paymentAt.isEqual(entry.paymentAt) &&
            existing.referenceNumber === entry.referenceNumber && existing.note === entry.note) {
          return { invoiceId: invoice.id, transactionId: key };
        }
        throw new HttpsError('already-exists', 'This payment retry key belongs to a different payment.');
      }
      if (voided) throw new HttpsError('failed-precondition', 'Cannot record a payment on a voided invoice.');
      const amount = current!.amountMinor;
      const paid = current!.paidMinor;
      if (!isMinor(amount, 1) || !isMinor(paid) || paid > amount ||
          (current!.currency != null && current!.currency !== 'LKR')) {
        throw new HttpsError('failed-precondition', 'Invoice amounts must be reconciled before recording a payment.');
      }
      if (entry.amountMinor > amount - paid) {
        throw new HttpsError('failed-precondition', 'Payment exceeds the outstanding balance.');
      }
      const studentId = id(current!.studentId);
      if ((await tx.get(db.collection('students').doc(studentId))).get('nurseryId') !== nurseryId) {
        throw new HttpsError('failed-precondition', 'Invoice student is outside this nursery.');
      }
      const history = await tx.get(ledger);
      let received = 0;
      const reference = entry.referenceNumber.toLowerCase();
      for (const row of history.docs) {
        const priorAmount = row.get('amountMinor');
        if (!isMinor(priorAmount, 1) || received + priorAmount > amount ||
            (row.get('nurseryId') ?? nurseryId) !== nurseryId ||
            (row.get('studentId') ?? studentId) !== studentId ||
            (row.get('invoiceId') ?? invoice.id) !== invoice.id ||
            (row.get('currency') ?? 'LKR') !== 'LKR') {
          throw new HttpsError('failed-precondition', 'Invoice ledger must be reconciled before recording a payment.');
        }
        received += priorAmount;
        const previousReference = row.get('referenceNumber');
        if (reference && typeof previousReference === 'string' &&
            previousReference.trim().toLowerCase() === reference) {
          throw new HttpsError('already-exists', 'This payment reference is already recorded on the invoice.');
        }
      }
      if (received !== paid) {
        throw new HttpsError('failed-precondition', 'Invoice ledger must be reconciled before recording a payment.');
      }
      const paidMinor = paid + entry.amountMinor;
      tx.create(transaction, {
        ...entry, nurseryId, studentId, invoiceId: invoice.id, currency: 'LKR',
        recordedBy: uid, createdAt: FieldValue.serverTimestamp(),
      });
      tx.update(invoice, {
        ...audit, currency: 'LKR', paidMinor, paymentMethod: entry.paymentMethod,
        status: paidMinor === amount ? 'paid' : 'partiallyPaid',
        ...(paidMinor === amount ? { paidAt: entry.paymentAt } : {}),
      });
      return { invoiceId: invoice.id, transactionId: key };
    }

    if (reason !== undefined) {
      if (!voided) {
        tx.update(invoice, {
          ...audit, status: 'voided', voidReason: reason,
          voidedAt: FieldValue.serverTimestamp(), voidedBy: uid,
        });
      }
      return { invoiceId: invoice.id };
    }

    if (!input) return invalid('Missing invoice.');
    if (voided) throw new HttpsError('failed-precondition', 'Voided invoices cannot be edited.');
    if (action === 'create' && !input.charges) return invalid('Invoice charges are required.');
    if (action === 'update' && input.charges && (current!.paidMinor !== 0 ||
        !(await tx.get(invoice.collection('transactions').limit(1))).empty)) {
      throw new HttpsError('failed-precondition', 'Invoices with payments allow only description, notes and due-date edits.');
    }
    const updates: Record<string, unknown> = { ...input.metadata, ...audit };
    if (input.charges) {
      const student = (await tx.get(db.collection('students').doc(input.charges.studentId))).data();
      if (student?.nurseryId !== nurseryId ||
          (student.status !== 'active' && input.charges.studentId !== current?.studentId)) {
        throw new HttpsError('failed-precondition', 'Select an active student at this nursery.');
      }
      const classroomId = input.charges.studentId === current?.studentId && typeof current?.classroomId === 'string'
        ? current.classroomId : student.classroomId ?? '';
      Object.assign(updates, input.charges, { classroomId, currency: 'LKR', status: 'pending' });
    }
    if (action === 'create') {
      tx.create(invoice, {
        ...updates, nurseryId, invoiceNumber: `SN-${invoice.id}`, paidMinor: 0,
        createdAt: FieldValue.serverTimestamp(), createdBy: uid,
      });
    } else {
      tx.update(invoice, updates);
    }
    return { invoiceId: invoice.id };
  });
}

export const adminBilling = onCall((request) => handleAdminBilling(request, getFirestore()));
