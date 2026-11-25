import { FieldPath, getFirestore, type Firestore } from 'firebase-admin/firestore';
import { HttpsError, onCall, type CallableRequest } from 'firebase-functions/v2/https';

/** Unassigned registrations are deliberately returned only through this admin endpoint. */
export async function handleListPendingAccounts(request: Pick<CallableRequest, 'auth' | 'data'>, db: Firestore) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  const {role, nurseryId} = request.auth.token;
  if (role !== 'admin' || typeof nurseryId !== 'string' || !nurseryId) {
    throw new HttpsError('permission-denied', 'Only nursery administrators can review registrations.');
  }
  const cursor = request.data?.cursor;
  if (cursor != null && (typeof cursor !== 'string' || !cursor || cursor.includes('/') || cursor.length > 128)) {
    throw new HttpsError('invalid-argument', 'Invalid registration cursor.');
  }
  let query = db.collection('users').where('accountStatus', '==', 'Pending Verification').orderBy(FieldPath.documentId()).limit(100);
  if (cursor) query = query.startAfter(cursor);
  const snapshot = await query.get();
  const accounts = snapshot.docs.flatMap(doc => {
    const data = doc.data();
    if ((data.nurseryId && data.nurseryId !== nurseryId) || !['parent', 'teacher'].includes(data.role) || typeof data.email !== 'string') return [];
    return [{uid: doc.id, fullName: typeof data.fullName === 'string' ? data.fullName : '', email: data.email,
      role: data.role, createdAt: data.createdAt?.toDate?.().toISOString() ?? null}];
  });
  return {accounts, nextCursor: snapshot.docs.length === 100 ? snapshot.docs.at(-1)!.id : null};
}

export const adminListPendingAccounts = onCall({region: 'us-central1'}, request => handleListPendingAccounts(request, getFirestore()));
